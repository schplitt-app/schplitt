//! `ReminderRepository` adapter for `PostgreSQL` (ADR 0008).

use application::ports::{RecordedReminders, ReminderRepository, RepositoryError, SentReminder};
use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use domain::{GroupId, MemberId};
use sqlx::types::Uuid;
use sqlx::{FromRow, PgPool, Postgres, Transaction};

use super::storage;

pub struct PgReminderRepository {
    pool: PgPool,
}

impl PgReminderRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Reminders of the same sender take turns, so nobody is reminded twice
/// within the interval. `NO KEY` leaves foreign key checks on the member,
/// such as for a new expense, free to go on.
const LOCK_SENDER: &str =
    "SELECT FROM group_members WHERE group_id = $1 AND id = $2 FOR NO KEY UPDATE";

/// The latest reminder per member within the interval (in microseconds),
/// and how long until the member can be reminded again.
const RECENT: &str = "
    SELECT member_id, max(created_at) AS sent_at,
           (extract(epoch FROM max(created_at) + make_interval(secs => $3::double precision / 1e6)
                                - now()) * 1e6)::bigint AS wait
    FROM payment_reminders
    WHERE group_id = $1 AND sender_id = $2
      AND created_at > now() - make_interval(secs => $3::double precision / 1e6)
    GROUP BY member_id
    ORDER BY member_id";

const INSERT: &str = "
    INSERT INTO payment_reminders (group_id, sender_id, member_id)
    SELECT $1, $2, unnest($3::uuid[])
    RETURNING member_id, created_at AS sent_at";

#[derive(FromRow)]
struct RecentRow {
    member_id: Uuid,
    sent_at: DateTime<Utc>,
    wait: i64,
}

#[derive(FromRow)]
struct SentRow {
    member_id: Uuid,
    sent_at: DateTime<Utc>,
}

impl From<SentRow> for SentReminder {
    fn from(row: SentRow) -> Self {
        Self {
            member: MemberId::from_uuid(row.member_id),
            sent_at: row.sent_at,
        }
    }
}

fn micros(interval: TimeDelta) -> i64 {
    interval.num_microseconds().unwrap_or(i64::MAX)
}

async fn recent(
    transaction: &mut Transaction<'_, Postgres>,
    group: GroupId,
    sender: MemberId,
    interval: TimeDelta,
) -> Result<Vec<RecentRow>, RepositoryError> {
    sqlx::query_as(RECENT)
        .bind(group.as_uuid())
        .bind(sender.as_uuid())
        .bind(micros(interval))
        .fetch_all(&mut **transaction)
        .await
        .map_err(storage)
}

#[async_trait]
impl ReminderRepository for PgReminderRepository {
    async fn record(
        &self,
        group: GroupId,
        sender: MemberId,
        members: &[MemberId],
        interval: TimeDelta,
    ) -> Result<RecordedReminders, RepositoryError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        sqlx::query(LOCK_SENDER)
            .bind(group.as_uuid())
            .bind(sender.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        let recent = recent(&mut transaction, group, sender, interval).await?;
        let mut wanted: Vec<MemberId> = members.to_vec();
        wanted.sort_unstable();
        wanted.dedup();
        let mut wait: Option<TimeDelta> = None;
        let mut due: Vec<Uuid> = Vec::new();
        for member in wanted {
            match recent.iter().find(|row| row.member_id == member.as_uuid()) {
                Some(row) => {
                    let left = TimeDelta::microseconds(row.wait.max(0));
                    wait = Some(wait.map_or(left, |wait| wait.min(left)));
                }
                None => due.push(member.as_uuid()),
            }
        }
        let mut recorded: Vec<SentReminder> = if due.is_empty() {
            Vec::new()
        } else {
            sqlx::query_as::<_, SentRow>(INSERT)
                .bind(group.as_uuid())
                .bind(sender.as_uuid())
                .bind(&due)
                .fetch_all(&mut *transaction)
                .await
                .map_err(storage)?
                .into_iter()
                .map(SentReminder::from)
                .collect()
        };
        transaction.commit().await.map_err(storage)?;
        recorded.sort_by_key(|reminder| reminder.member);
        Ok(RecordedReminders { recorded, wait })
    }

    async fn sent_within(
        &self,
        group: GroupId,
        sender: MemberId,
        interval: TimeDelta,
    ) -> Result<Vec<SentReminder>, RepositoryError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        let recent = recent(&mut transaction, group, sender, interval).await?;
        transaction.commit().await.map_err(storage)?;
        Ok(recent
            .into_iter()
            .map(|row| SentReminder {
                member: MemberId::from_uuid(row.member_id),
                sent_at: row.sent_at,
            })
            .collect())
    }
}

#[cfg(test)]
mod tests;
