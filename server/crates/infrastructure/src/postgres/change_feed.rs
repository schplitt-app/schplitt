//! `ChangeFeed` adapter: reads `change_log`, the joins in `activities` and
//! `payment_reminders` from the notification cursor up to the oldest
//! transaction still running, like a sync pull (ADR 0007), and moves the
//! cursor there before anything is sent, so an event is notified at most
//! once (ADR 0008).

use application::ports::{ChangeFeed, RepositoryError};
use async_trait::async_trait;
use domain::{
    ChangeKind, ExpenseId, GroupId, MemberId, Notification, NotificationEvent, PaymentId, Subject,
    UserId,
};
use sqlx::types::Uuid;
use sqlx::{FromRow, PgPool};

use super::{corrupt, storage};

pub struct PgChangeFeed {
    pool: PgPool,
}

impl PgChangeFeed {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Servers that share the database take turns. An advisory lock, unlike
/// a row lock, does not give the transaction an ID, which would hold
/// back the oldest running transaction for everyone else.
const LOCK: &str = "SELECT pg_advisory_xact_lock(hashtext('notification_cursor'))";

const OLDEST_RUNNING: &str = "SELECT pg_snapshot_xmin(pg_current_snapshot())::text";

const CURSOR: &str = "SELECT tx::text FROM notification_cursor";

/// Moves the cursor only past events, so a quiet server does not write
/// every few seconds. The range it skips holds no events, and none can
/// come: its transactions have ended.
const ADVANCE: &str = "
    UPDATE notification_cursor c SET tx = $2::text::xid8, updated_at = now()
    WHERE EXISTS (SELECT 1 FROM change_log
                  WHERE tx >= $1::text::xid8 AND tx < $2::text::xid8)
       OR EXISTS (SELECT 1 FROM activities
                  WHERE event = 'joined' AND tx >= $1::text::xid8 AND tx < $2::text::xid8)
       OR EXISTS (SELECT 1 FROM payment_reminders
                  WHERE tx >= $1::text::xid8 AND tx < $2::text::xid8)";

/// After a backup was restored into a new cluster, transaction IDs start
/// low again; the cursor starts over from there.
const RESET: &str = "UPDATE notification_cursor SET tx = $1::text::xid8, updated_at = now()";

/// The members taken off expenses in the window have been read, or will
/// never be: the job reads every window once.
const FORGET_REMOVED: &str = "DELETE FROM removed_participants WHERE tx < $1::text::xid8";

/// After a reset, the notes from the old history (from the old cursor on)
/// would never be read.
const FORGET_OLD_HISTORY: &str = "DELETE FROM removed_participants WHERE tx >= $1::text::xid8";

/// The events in the window with the users they concern now:
///
/// * changes of expenses and payments, once per entry, kind and author,
///   with the users the entry names, and for a changed expense those
///   it named before the change;
/// * joins (entity `member`, the member who joined), with every member;
/// * reminders (entity `reminder`, the member who sent it), with the
///   member reminded.
///
/// Events older than ten minutes are no news any more; they only come
/// after the server was down, or behind a transaction that ran that long.
const EVENTS: &str = "
    WITH listening AS (
        SELECT m.group_id, m.id, m.user_id FROM group_members m
        WHERE m.user_id IS NOT NULL AND m.deleted_at IS NULL
          AND NOT EXISTS (SELECT 1 FROM muted_groups q
                          WHERE q.group_id = m.group_id AND q.member_id = m.id)
    ), events AS (
        SELECT l.tx, l.group_id, l.entity, l.entity_id, l.event, l.actor,
               ARRAY(
                   SELECT m.user_id FROM listening m
                   WHERE m.group_id = l.group_id
                     AND m.id IN (
                         SELECT member_id FROM expense_payers
                         WHERE l.entity = 'expense' AND expense_id = l.entity_id
                         UNION ALL
                         SELECT member_id FROM expense_shares
                         WHERE l.entity = 'expense' AND expense_id = l.entity_id
                         UNION ALL
                         SELECT unnest(ARRAY[from_member_id, to_member_id]) FROM settlements
                         WHERE l.entity = 'payment' AND id = l.entity_id
                         UNION ALL
                         SELECT member_id FROM removed_participants
                         WHERE l.entity = 'expense' AND l.event = 'changed'
                           AND expense_id = l.entity_id
                           AND tx >= $1::text::xid8 AND tx < $2::text::xid8)
               ) AS participants
        FROM (
            SELECT group_id, entity, entity_id, event, actor, min(tx) AS tx
            FROM change_log
            WHERE tx >= $1::text::xid8 AND tx < $2::text::xid8
              AND event IS NOT NULL AND entity IN ('expense', 'payment')
              AND created_at > now() - interval '10 minutes'
            GROUP BY group_id, entity, entity_id, event, actor
        ) l
        WHERE l.event = 'deleted' OR NOT EXISTS (
            SELECT 1 FROM expenses
            WHERE l.entity = 'expense' AND id = l.entity_id AND deleted_at IS NOT NULL
            UNION ALL
            SELECT 1 FROM settlements
            WHERE l.entity = 'payment' AND id = l.entity_id AND deleted_at IS NOT NULL)
        UNION ALL
        SELECT a.tx, a.group_id, 'member', a.entity_id, 'joined', j.user_id,
               ARRAY(SELECT m.user_id FROM listening m WHERE m.group_id = a.group_id)
        FROM activities a
        JOIN group_members j ON j.id = a.entity_id AND j.deleted_at IS NULL
        WHERE a.event = 'joined' AND a.tx >= $1::text::xid8 AND a.tx < $2::text::xid8
          AND a.created_at > now() - interval '10 minutes'
        UNION ALL
        SELECT r.tx, r.group_id, 'reminder', r.sender_id, 'sent', s.user_id,
               ARRAY(SELECT m.user_id FROM listening m WHERE m.id = r.member_id)
        FROM payment_reminders r
        JOIN group_members s ON s.id = r.sender_id
        WHERE r.tx >= $1::text::xid8 AND r.tx < $2::text::xid8
          AND r.created_at > now() - interval '10 minutes'
    )
    SELECT e.group_id, e.entity, e.entity_id, e.event, e.actor, e.participants
    FROM events e
    JOIN groups g ON g.id = e.group_id AND g.deleted_at IS NULL
    ORDER BY e.tx, e.entity, e.entity_id, e.event";

#[derive(FromRow)]
struct ChangeRow {
    group_id: Uuid,
    entity: String,
    entity_id: Uuid,
    event: String,
    actor: Option<Uuid>,
    participants: Vec<Uuid>,
}

impl TryFrom<ChangeRow> for NotificationEvent {
    type Error = RepositoryError;

    fn try_from(row: ChangeRow) -> Result<Self, Self::Error> {
        let kind = || match row.event.as_str() {
            "created" => Ok(ChangeKind::Created),
            "changed" => Ok(ChangeKind::Changed),
            "deleted" => Ok(ChangeKind::Deleted),
            _ => Err(corrupt("unknown event in the change log")),
        };
        let subject = match row.entity.as_str() {
            "expense" => Subject::Expense(ExpenseId::from_uuid(row.entity_id), kind()?),
            "payment" => Subject::Payment(PaymentId::from_uuid(row.entity_id), kind()?),
            "member" => Subject::MemberJoined(MemberId::from_uuid(row.entity_id)),
            "reminder" => Subject::PaymentReminder(MemberId::from_uuid(row.entity_id)),
            _ => return Err(corrupt("unknown entity in the change log")),
        };
        Ok(Self {
            notification: Notification {
                group: GroupId::from_uuid(row.group_id),
                subject,
            },
            actor: row.actor.map(UserId::from_uuid),
            participants: row
                .participants
                .into_iter()
                .map(UserId::from_uuid)
                .collect(),
        })
    }
}

#[async_trait]
impl ChangeFeed for PgChangeFeed {
    async fn take(&self) -> Result<Vec<NotificationEvent>, RepositoryError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        sqlx::query(LOCK)
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        let until: String = sqlx::query_scalar(OLDEST_RUNNING)
            .fetch_one(&mut *transaction)
            .await
            .map_err(storage)?;
        let since: String = sqlx::query_scalar(CURSOR)
            .fetch_one(&mut *transaction)
            .await
            .map_err(storage)?;
        let (since_value, until_value): (u64, u64) = (
            since.parse().map_err(storage)?,
            until.parse().map_err(storage)?,
        );
        if since_value > until_value {
            sqlx::query(RESET)
                .bind(&until)
                .execute(&mut *transaction)
                .await
                .map_err(storage)?;
            sqlx::query(FORGET_OLD_HISTORY)
                .bind(&since)
                .execute(&mut *transaction)
                .await
                .map_err(storage)?;
            transaction.commit().await.map_err(storage)?;
            return Ok(Vec::new());
        }
        let rows: Vec<ChangeRow> = sqlx::query_as(EVENTS)
            .bind(&since)
            .bind(&until)
            .fetch_all(&mut *transaction)
            .await
            .map_err(storage)?;
        sqlx::query(ADVANCE)
            .bind(&since)
            .bind(&until)
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        sqlx::query(FORGET_REMOVED)
            .bind(&until)
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        transaction.commit().await.map_err(storage)?;
        rows.into_iter().map(NotificationEvent::try_from).collect()
    }
}

#[cfg(test)]
mod tests;
