//! `ReceiptRepository` adapter: what the server knows of receipts, in
//! `PostgreSQL` (ADR 0006). The files are in the `ReceiptStorage`.

use application::ports::{
    NewReceipt, ReceiptRepository, RepositoryError, StoredReceipt, WriteError,
};
use async_trait::async_trait;
use chrono::TimeDelta;
use domain::{ContentHash, ExpenseId, GroupId, MemberId, Receipt, ReceiptId, ReceiptType, UserId};
use sqlx::types::Uuid;
use sqlx::{PgConnection, PgPool};

use super::sync_repository::{ChangeWindow, Slice};
use super::{corrupt, is_id_taken, missed, storage};

pub struct PgReceiptRepository {
    pool: PgPool,
}

impl PgReceiptRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Receipts that count: neither they, their expense nor their group is
/// deleted. The uploader shows as their member in the group, also after
/// they left.
macro_rules! select_receipts {
    ($($condition:literal),*) => {
        concat!(
            "SELECT r.id, r.expense_id, r.media_type, r.size, r.sha256, r.storage_key,
                    m.id AS created_by, r.version
             FROM receipts r
             JOIN expenses e ON e.group_id = r.group_id AND e.id = r.expense_id
             JOIN groups g ON g.id = r.group_id
             LEFT JOIN group_members m ON m.group_id = r.group_id AND m.user_id = r.created_by
             WHERE r.group_id = $1 AND r.deleted_at IS NULL AND e.deleted_at IS NULL
               AND g.deleted_at IS NULL",
            $(" AND ", $condition,)*
        )
    };
}

const LIST_RECEIPTS: &str = concat!(select_receipts!("r.expense_id = $2"), " ORDER BY r.id");

const FIND_RECEIPT: &str = select_receipts!("r.expense_id = $2", "r.id = $3");

/// Those after `$2` by ID, up to `$3` of them (`NULL`: all).
const ALL_RECEIPTS: &str = concat!(
    select_receipts!("($2::uuid IS NULL OR r.id > $2)"),
    " ORDER BY r.id LIMIT $3"
);

/// Receipts that changed in the transactions from `$2` up to `$3`, not
/// including it (see `PgSyncRepository`).
const CHANGED_RECEIPTS: &str = concat!(
    select_receipts!(
        "r.id IN (SELECT entity_id FROM change_log
                  WHERE group_id = $1 AND entity = 'receipt'
                    AND tx >= $2::text::xid8 AND tx < $3::text::xid8)"
    ),
    " ORDER BY r.id"
);

/// Deleted receipts of expenses that are not deleted; those of deleted
/// expenses go with them.
const DELETED_RECEIPTS: &str = "
    SELECT r.id FROM receipts r
    JOIN expenses e ON e.group_id = r.group_id AND e.id = r.expense_id
    WHERE r.group_id = $1 AND r.deleted_at IS NOT NULL AND e.deleted_at IS NULL
      AND r.id IN (SELECT entity_id FROM change_log
                   WHERE group_id = $1 AND entity = 'receipt'
                     AND tx >= $2::text::xid8 AND tx < $3::text::xid8)
    ORDER BY r.id";

/// Locks the expense, if it and its group are not deleted, so receipts of
/// one expense are added one after another; returns how many it has. The
/// lock only makes changes of the expense itself wait, briefly.
const LOCK_EXPENSE: &str = "
    SELECT (SELECT count(*) FROM receipts r
            WHERE r.group_id = $1 AND r.expense_id = $2 AND r.deleted_at IS NULL)
    FROM expenses e JOIN groups g ON g.id = e.group_id
    WHERE e.group_id = $1 AND e.id = $2 AND e.deleted_at IS NULL AND g.deleted_at IS NULL
    FOR UPDATE OF e";

const INSERT_RECEIPT: &str = "
    INSERT INTO receipts (id, group_id, expense_id, media_type, size, sha256, storage_key,
                          created_by, updated_by)
    VALUES ($3, $1, $2, $4, $5, $6, $7, $8, $8)";

const DELETE_RECEIPT: &str = "
    UPDATE receipts
    SET deleted_at = now(), version = version + 1, updated_at = now(), updated_by = $5
    WHERE group_id = $1 AND expense_id = $2 AND id = $3 AND version = $4 AND deleted_at IS NULL
      AND EXISTS (
          SELECT 1 FROM expenses e JOIN groups g ON g.id = e.group_id
          WHERE e.group_id = $1 AND e.id = $2 AND e.deleted_at IS NULL
            AND g.deleted_at IS NULL)";

const RECEIPT_VERSION: &str = concat!(
    "SELECT version FROM (",
    select_receipts!("r.expense_id = $2", "r.id = $3"),
    ") AS found"
);

const TO_PURGE: &str = "
    SELECT r.id, r.storage_key FROM receipts r
    JOIN expenses e ON e.group_id = r.group_id AND e.id = r.expense_id
    JOIN groups g ON g.id = r.group_id
    WHERE r.purged_at IS NULL
      AND (r.deleted_at IS NOT NULL OR e.deleted_at IS NOT NULL OR g.deleted_at IS NOT NULL)
      AND ($1::uuid IS NULL OR r.id > $1)
    ORDER BY r.id
    LIMIT $2";

const PURGED: &str = "UPDATE receipts SET purged_at = now(), updated_at = now() WHERE id = $1";

/// The latest `$3` receipts the user added within the last `$2`, deleted
/// ones included: if there are as many, how long until the oldest of them
/// leaves the window.
const UPLOAD_WAIT: &str = "
    SELECT min(created_at) + $2 - now() FROM (
        SELECT created_at FROM receipts
        WHERE created_by = $1 AND created_at > now() - $2
        ORDER BY created_at DESC
        LIMIT $3
    ) latest
    HAVING count(*) >= $3";

const KNOWN_KEYS: &str =
    "SELECT storage_key FROM receipts WHERE storage_key = ANY($1) AND purged_at IS NULL";

#[derive(sqlx::FromRow)]
struct ReceiptRow {
    id: Uuid,
    expense_id: Uuid,
    media_type: String,
    size: i64,
    sha256: Vec<u8>,
    storage_key: String,
    created_by: Option<Uuid>,
    version: i64,
}

impl TryFrom<ReceiptRow> for StoredReceipt {
    type Error = RepositoryError;

    fn try_from(row: ReceiptRow) -> Result<Self, Self::Error> {
        let kind = ReceiptType::from_media_type(&row.media_type)
            .ok_or_else(|| corrupt("unknown receipt media type"))?;
        let hash: [u8; 32] = row
            .sha256
            .try_into()
            .map_err(|_| corrupt("a receipt hash is not 32 bytes"))?;
        Ok(Self {
            receipt: Receipt {
                id: ReceiptId::from_uuid(row.id),
                expense: ExpenseId::from_uuid(row.expense_id),
                kind,
                size: u64::try_from(row.size).map_err(storage)?,
                hash: ContentHash(hash),
                created_by: row.created_by.map(MemberId::from_uuid),
                version: row.version,
            },
            storage_key: row.storage_key,
        })
    }
}

fn receipts(rows: Vec<ReceiptRow>) -> Result<Vec<Receipt>, RepositoryError> {
    rows.into_iter()
        .map(|row| StoredReceipt::try_from(row).map(|stored| stored.receipt))
        .collect()
}

/// A taken ID, or a taken storage key, which holds the ID.
fn write_error(error: sqlx::Error) -> WriteError {
    if is_id_taken(&error, "receipts_pkey") || is_id_taken(&error, "receipts_storage_key_key") {
        return WriteError::IdTaken;
    }
    WriteError::Storage(storage(error))
}

impl PgReceiptRepository {
    /// The receipts that changed in `window` and count, and the IDs of
    /// those deleted; without a window, every receipt that counts.
    pub(super) async fn changes_in(
        connection: &mut PgConnection,
        group: GroupId,
        window: Option<&ChangeWindow>,
        slice: &Slice,
    ) -> Result<(Vec<Receipt>, Vec<ReceiptId>), RepositoryError> {
        let Some(window) = window else {
            if slice.none {
                return Ok((Vec::new(), Vec::new()));
            }
            let rows = sqlx::query_as::<_, ReceiptRow>(ALL_RECEIPTS)
                .bind(group.as_uuid())
                .bind(slice.after)
                .bind(slice.limit)
                .fetch_all(&mut *connection)
                .await
                .map_err(storage)?;
            return Ok((receipts(rows)?, Vec::new()));
        };
        let rows = sqlx::query_as::<_, ReceiptRow>(CHANGED_RECEIPTS)
            .bind(group.as_uuid())
            .bind(window.since())
            .bind(window.until())
            .fetch_all(&mut *connection)
            .await
            .map_err(storage)?;
        let deleted = sqlx::query_scalar(DELETED_RECEIPTS)
            .bind(group.as_uuid())
            .bind(window.since())
            .bind(window.until())
            .fetch_all(&mut *connection)
            .await
            .map_err(storage)?
            .into_iter()
            .map(ReceiptId::from_uuid)
            .collect();
        Ok((receipts(rows)?, deleted))
    }
}

#[async_trait]
impl ReceiptRepository for PgReceiptRepository {
    async fn list(
        &self,
        group: GroupId,
        expense: ExpenseId,
    ) -> Result<Vec<Receipt>, RepositoryError> {
        let rows = sqlx::query_as::<_, ReceiptRow>(LIST_RECEIPTS)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        receipts(rows)
    }

    async fn find(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
    ) -> Result<Option<StoredReceipt>, RepositoryError> {
        sqlx::query_as::<_, ReceiptRow>(FIND_RECEIPT)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(StoredReceipt::try_from)
            .transpose()
    }

    async fn add(
        &self,
        group: GroupId,
        expense: ExpenseId,
        receipt: &NewReceipt,
        by: UserId,
    ) -> Result<Receipt, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        let count: i64 = sqlx::query_scalar(LOCK_EXPENSE)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(storage)?
            .ok_or(WriteError::NotFound)?;
        if usize::try_from(count).map_err(storage)? >= Receipt::MAX_PER_EXPENSE {
            return Err(WriteError::TooManyReceipts);
        }
        sqlx::query(INSERT_RECEIPT)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .bind(receipt.id.as_uuid())
            .bind(receipt.kind.media_type())
            .bind(i64::try_from(receipt.size).map_err(storage)?)
            .bind(receipt.hash.0.as_slice())
            .bind(&receipt.storage_key)
            .bind(by.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(write_error)?;
        let added = sqlx::query_as::<_, ReceiptRow>(FIND_RECEIPT)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .bind(receipt.id.as_uuid())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(storage)?
            .ok_or_else(|| corrupt("receipt missing after writing it"))?;
        transaction.commit().await.map_err(storage)?;
        Ok(StoredReceipt::try_from(added)?.receipt)
    }

    async fn delete(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError> {
        let deleted = sqlx::query(DELETE_RECEIPT)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(by.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?
            .rows_affected();
        if deleted == 1 {
            return Ok(());
        }
        let current = sqlx::query_scalar(RECEIPT_VERSION)
            .bind(group.as_uuid())
            .bind(expense.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        Err(missed(current, version, WriteError::VersionConflict))
    }

    async fn to_purge(
        &self,
        after: Option<ReceiptId>,
        limit: usize,
    ) -> Result<Vec<(ReceiptId, String)>, RepositoryError> {
        let rows: Vec<(Uuid, String)> = sqlx::query_as(TO_PURGE)
            .bind(after.map(ReceiptId::as_uuid))
            .bind(i64::try_from(limit).map_err(storage)?)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        Ok(rows
            .into_iter()
            .map(|(id, key)| (ReceiptId::from_uuid(id), key))
            .collect())
    }

    async fn purged(&self, id: ReceiptId) -> Result<(), RepositoryError> {
        sqlx::query(PURGED)
            .bind(id.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(())
    }

    async fn upload_wait(
        &self,
        user: UserId,
        interval: TimeDelta,
        limit: usize,
    ) -> Result<Option<TimeDelta>, RepositoryError> {
        let wait: Option<sqlx::postgres::types::PgInterval> = sqlx::query_scalar(UPLOAD_WAIT)
            .bind(user.as_uuid())
            .bind(interval)
            .bind(i64::try_from(limit).map_err(storage)?)
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        Ok(wait.map(|wait| {
            TimeDelta::microseconds(wait.microseconds) + TimeDelta::days(i64::from(wait.days))
        }))
    }

    async fn known_keys(&self, keys: &[String]) -> Result<Vec<String>, RepositoryError> {
        sqlx::query_scalar(KNOWN_KEYS)
            .bind(keys)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)
    }
}

#[cfg(test)]
mod tests;
