//! `PaymentRepository` adapter: payments between members in `PostgreSQL`,
//! stored in the table `settlements` (ADR 0005).

use application::ports::{
    Page, PageCursor, PaymentPage, PaymentRepository, RepositoryError, WriteError,
};
use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{
    Currency, GroupId, MemberId, Money, Note, Payment, PaymentDetails, PaymentId, UserId,
};
use sqlx::error::ErrorKind;
use sqlx::types::Uuid;
use sqlx::{PgConnection, PgPool, Postgres, Transaction};

use super::sync_repository::{ChangeWindow, Slice};
use super::{is_id_taken, lock_group, mark_agent, missed, rate, rate_source, storage};

pub struct PgPaymentRepository {
    pool: PgPool,
}

impl PgPaymentRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// The creator shows as their member in the group, also after they left.
/// The base amount is in the group's base currency.
macro_rules! select_payments {
    ($($condition:literal),*) => {
        concat!(
            "SELECT t.id, t.from_member_id, t.to_member_id, t.amount, t.currency,
                    t.exchange_rate::text AS exchange_rate, t.rate_source, t.base_amount,
                    g.base_currency, t.settled_on, t.note, m.id AS created_by, t.version
             FROM settlements t
             JOIN groups g ON g.id = t.group_id
             LEFT JOIN group_members m ON m.group_id = t.group_id AND m.user_id = t.created_by
             WHERE t.group_id = $1 AND t.deleted_at IS NULL",
            $(" AND ", $condition,)*
        )
    };
}

const FIRST_PAGE: &str = concat!(
    select_payments!(),
    " ORDER BY t.settled_on DESC, t.id DESC LIMIT $2"
);

const NEXT_PAGE: &str = concat!(
    select_payments!("(t.settled_on, t.id) < ($3, $4)"),
    " ORDER BY t.settled_on DESC, t.id DESC LIMIT $2"
);

const FIND_PAYMENT: &str = select_payments!("t.id = $2");

/// Those after `$2` by ID, up to `$3` of them (`NULL`: all).
const ALL_PAYMENTS: &str = concat!(
    select_payments!("($2::uuid IS NULL OR t.id > $2)"),
    " ORDER BY t.id LIMIT $3"
);

const PAYMENTS_BY_ID: &str = select_payments!("t.id = ANY($2)");

/// Payments that changed in the transactions from `$2` up to `$3`, not
/// including it (see `PgSyncRepository`).
const CHANGED_PAYMENTS: &str = concat!(
    select_payments!(
        "t.id IN (SELECT entity_id FROM change_log
                  WHERE group_id = $1 AND entity = 'payment'
                    AND tx >= $2::text::xid8 AND tx < $3::text::xid8)"
    ),
    " ORDER BY t.id"
);

const DELETED_PAYMENTS: &str = "
    SELECT id FROM settlements
    WHERE group_id = $1 AND deleted_at IS NOT NULL
      AND id IN (SELECT entity_id FROM change_log
                 WHERE group_id = $1 AND entity = 'payment'
                   AND tx >= $2::text::xid8 AND tx < $3::text::xid8)
    ORDER BY id";

const INSERT_PAYMENT: &str = "
    INSERT INTO settlements (id, group_id, from_member_id, to_member_id, amount, currency,
                             exchange_rate, rate_source, base_amount, settled_on, note,
                             created_by, updated_by)
    VALUES (coalesce($12, uuidv7()), $1, $2, $3, $4, $5, $6::numeric, $7, $8, $9, $10, $11, $11)
    RETURNING id";

const UPDATE_PAYMENT: &str = "
    UPDATE settlements
    SET from_member_id = $4, to_member_id = $5, amount = $6, currency = $7,
        exchange_rate = $8::numeric, rate_source = $9, base_amount = $10, settled_on = $11,
        note = $12, version = version + 1, updated_at = now(), updated_by = $13
    WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
    RETURNING id";

const DELETE_PAYMENT: &str = "
    UPDATE settlements
    SET deleted_at = now(), version = version + 1, updated_at = now(), updated_by = $4
    WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
      AND EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)";

const PAYMENT_VERSION: &str = "
    SELECT t.version FROM settlements t JOIN groups g ON g.id = t.group_id
    WHERE t.group_id = $1 AND t.id = $2 AND t.deleted_at IS NULL AND g.deleted_at IS NULL";

#[derive(sqlx::FromRow)]
struct PaymentRow {
    id: Uuid,
    from_member_id: Uuid,
    to_member_id: Uuid,
    amount: i64,
    currency: String,
    exchange_rate: Option<String>,
    rate_source: Option<String>,
    base_amount: i64,
    base_currency: String,
    settled_on: NaiveDate,
    note: Option<String>,
    created_by: Option<Uuid>,
    version: i64,
}

impl TryFrom<PaymentRow> for Payment {
    type Error = RepositoryError;

    fn try_from(row: PaymentRow) -> Result<Self, Self::Error> {
        let note = match row.note {
            Some(note) => Note::parse(&note).map_err(storage)?,
            None => None,
        };
        Ok(Self {
            id: PaymentId::from_uuid(row.id),
            details: PaymentDetails {
                from: MemberId::from_uuid(row.from_member_id),
                to: MemberId::from_uuid(row.to_member_id),
                amount: Money::new(
                    row.amount,
                    Currency::from_code(&row.currency).map_err(storage)?,
                ),
                rate: rate(row.exchange_rate, row.rate_source)?,
                paid_on: row.settled_on,
                note,
            },
            base_amount: Money::new(
                row.base_amount,
                Currency::from_code(&row.base_currency).map_err(storage)?,
            ),
            created_by: row.created_by.map(MemberId::from_uuid),
            version: row.version,
        })
    }
}

/// Sender and receiver must be members of the group, removed or not;
/// the composite foreign keys refuse anyone else.
fn write_error(error: sqlx::Error) -> WriteError {
    if is_id_taken(&error, "settlements_pkey") {
        return WriteError::IdTaken;
    }
    if let sqlx::Error::Database(database) = &error
        && database.kind() == ErrorKind::ForeignKeyViolation
    {
        return WriteError::MemberUnknown;
    }
    WriteError::Storage(storage(error))
}

impl PgPaymentRepository {
    /// Reads one payment, inside a transaction or not.
    async fn find_in(
        connection: &mut PgConnection,
        group: GroupId,
        id: PaymentId,
    ) -> Result<Option<Payment>, RepositoryError> {
        sqlx::query_as::<_, PaymentRow>(FIND_PAYMENT)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(connection)
            .await
            .map_err(storage)?
            .map(Payment::try_from)
            .transpose()
    }

    /// The payments with these IDs that are not deleted, in no order.
    pub(super) async fn by_ids(
        connection: &mut PgConnection,
        group: GroupId,
        ids: &[Uuid],
    ) -> Result<Vec<Payment>, RepositoryError> {
        sqlx::query_as::<_, PaymentRow>(PAYMENTS_BY_ID)
            .bind(group.as_uuid())
            .bind(ids)
            .fetch_all(connection)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Payment::try_from)
            .collect()
    }

    /// The payments that changed in `window` and are not deleted, and the
    /// IDs of those that are; without a window, every payment that is not
    /// deleted.
    pub(super) async fn changes_in(
        connection: &mut PgConnection,
        group: GroupId,
        window: Option<&ChangeWindow>,
        slice: &Slice,
    ) -> Result<(Vec<Payment>, Vec<PaymentId>), RepositoryError> {
        let Some(window) = window else {
            if slice.none {
                return Ok((Vec::new(), Vec::new()));
            }
            let payments = sqlx::query_as::<_, PaymentRow>(ALL_PAYMENTS)
                .bind(group.as_uuid())
                .bind(slice.after)
                .bind(slice.limit)
                .fetch_all(&mut *connection)
                .await
                .map_err(storage)?
                .into_iter()
                .map(Payment::try_from)
                .collect::<Result<_, _>>()?;
            return Ok((payments, Vec::new()));
        };
        let changed = sqlx::query_as::<_, PaymentRow>(CHANGED_PAYMENTS)
            .bind(group.as_uuid())
            .bind(window.since())
            .bind(window.until())
            .fetch_all(&mut *connection)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Payment::try_from)
            .collect::<Result<_, _>>()?;
        let deleted = sqlx::query_scalar(DELETED_PAYMENTS)
            .bind(group.as_uuid())
            .bind(window.since())
            .bind(window.until())
            .fetch_all(&mut *connection)
            .await
            .map_err(storage)?
            .into_iter()
            .map(PaymentId::from_uuid)
            .collect();
        Ok((changed, deleted))
    }

    /// Reads the payment just written and commits.
    async fn finish(
        mut transaction: Transaction<'_, Postgres>,
        group: GroupId,
        id: Uuid,
    ) -> Result<Payment, WriteError> {
        let written = Self::find_in(&mut transaction, group, PaymentId::from_uuid(id))
            .await?
            .ok_or_else(|| RepositoryError("payment missing after writing it".into()))?;
        transaction.commit().await.map_err(storage)?;
        Ok(written)
    }

    /// Why a write that named `version` found no payment.
    async fn missed(&self, group: GroupId, id: PaymentId, version: i64) -> WriteError {
        let current = sqlx::query_scalar(PAYMENT_VERSION)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await;
        match current {
            Ok(current) => missed(current, version, WriteError::VersionConflict),
            Err(error) => WriteError::Storage(storage(error)),
        }
    }
}

#[async_trait]
impl PaymentRepository for PgPaymentRepository {
    async fn list(
        &self,
        group: GroupId,
        after: Option<PageCursor<PaymentId>>,
        limit: usize,
    ) -> Result<PaymentPage, RepositoryError> {
        // One more than asked tells whether there is another page.
        let fetch = i64::try_from(limit).map_err(storage)?.saturating_add(1);
        let query = match after {
            None => sqlx::query_as::<_, PaymentRow>(FIRST_PAGE)
                .bind(group.as_uuid())
                .bind(fetch),
            Some(after) => sqlx::query_as::<_, PaymentRow>(NEXT_PAGE)
                .bind(group.as_uuid())
                .bind(fetch)
                .bind(after.date)
                .bind(after.id.as_uuid()),
        };
        let payments = query
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Payment::try_from)
            .collect::<Result<Vec<_>, _>>()?;
        Ok(Page::of_fetched(payments, limit, |payment| {
            PageCursor::from(payment)
        }))
    }

    async fn find(
        &self,
        group: GroupId,
        id: PaymentId,
    ) -> Result<Option<Payment>, RepositoryError> {
        let mut connection = self.pool.acquire().await.map_err(storage)?;
        Self::find_in(&mut connection, group, id).await
    }

    async fn add(
        &self,
        group: GroupId,
        id: Option<PaymentId>,
        details: &PaymentDetails,
        base_amount: Money,
        by: UserId,
    ) -> Result<Payment, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        lock_group(&mut transaction, group, base_amount.currency()).await?;
        mark_agent(&mut transaction).await?;
        let id: Uuid = sqlx::query_scalar(INSERT_PAYMENT)
            .bind(group.as_uuid())
            .bind(details.from.as_uuid())
            .bind(details.to.as_uuid())
            .bind(details.amount.minor())
            .bind(details.amount.currency().code())
            .bind(details.rate.map(|rate| rate.value.to_string()))
            .bind(details.rate.map(|rate| rate_source(rate.source)))
            .bind(base_amount.minor())
            .bind(details.paid_on)
            .bind(details.note.as_ref().map(Note::as_str))
            .bind(by.as_uuid())
            .bind(id.map(PaymentId::as_uuid))
            .fetch_one(&mut *transaction)
            .await
            .map_err(write_error)?;
        Self::finish(transaction, group, id).await
    }

    async fn update(
        &self,
        group: GroupId,
        id: PaymentId,
        version: i64,
        details: &PaymentDetails,
        base_amount: Money,
        by: UserId,
    ) -> Result<Payment, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        lock_group(&mut transaction, group, base_amount.currency()).await?;
        mark_agent(&mut transaction).await?;
        let updated: Option<Uuid> = sqlx::query_scalar(UPDATE_PAYMENT)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(details.from.as_uuid())
            .bind(details.to.as_uuid())
            .bind(details.amount.minor())
            .bind(details.amount.currency().code())
            .bind(details.rate.map(|rate| rate.value.to_string()))
            .bind(details.rate.map(|rate| rate_source(rate.source)))
            .bind(base_amount.minor())
            .bind(details.paid_on)
            .bind(details.note.as_ref().map(Note::as_str))
            .bind(by.as_uuid())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(write_error)?;
        if updated.is_none() {
            drop(transaction);
            return Err(self.missed(group, id, version).await);
        }
        Self::finish(transaction, group, id.as_uuid()).await
    }

    async fn delete(
        &self,
        group: GroupId,
        id: PaymentId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError> {
        let deleted = sqlx::query(DELETE_PAYMENT)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(by.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?
            .rows_affected();
        if deleted == 1 {
            Ok(())
        } else {
            Err(self.missed(group, id, version).await)
        }
    }
}

#[cfg(test)]
mod tests;
