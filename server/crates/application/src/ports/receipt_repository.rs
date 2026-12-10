//! Port: what the server knows of receipts; their files are in
//! [`super::ReceiptStorage`] (ADR 0006).

use async_trait::async_trait;
use chrono::TimeDelta;
use domain::{ContentHash, ExpenseId, GroupId, Receipt, ReceiptId, ReceiptType, UserId};

use crate::ports::{RepositoryError, WriteError};

/// A receipt to store, whose file is already in the storage.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewReceipt {
    pub id: ReceiptId,
    pub kind: ReceiptType,
    pub size: u64,
    pub hash: ContentHash,
    pub storage_key: String,
}

/// A receipt with the key of its file.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StoredReceipt {
    pub receipt: Receipt,
    pub storage_key: String,
}

/// Reads only see receipts that are not deleted, of expenses and groups
/// that are not deleted. Writes that take a version apply only if the
/// stored version is still that one, and increase it.
#[async_trait]
pub trait ReceiptRepository: Send + Sync {
    /// The expense's receipts, oldest first.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(
        &self,
        group: GroupId,
        expense: ExpenseId,
    ) -> Result<Vec<Receipt>, RepositoryError>;

    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
    ) -> Result<Option<StoredReceipt>, RepositoryError>;

    /// Adds receipts of one expense one after another, so it never gets
    /// more than [`Receipt::MAX_PER_EXPENSE`].
    ///
    /// # Errors
    ///
    /// [`WriteError::NotFound`] if the expense or group was deleted,
    /// [`WriteError::TooManyReceipts`], [`WriteError::IdTaken`], or
    /// [`WriteError::Storage`].
    async fn add(
        &self,
        group: GroupId,
        expense: ExpenseId,
        receipt: &NewReceipt,
        by: UserId,
    ) -> Result<Receipt, WriteError>;

    /// How long until the user may add another receipt, if they added
    /// `limit` or more within the last `interval`, deleted ones included:
    /// until the oldest of the latest `limit` is older than `interval`.
    /// `None` if they may now.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn upload_wait(
        &self,
        user: UserId,
        interval: TimeDelta,
        limit: usize,
    ) -> Result<Option<TimeDelta>, RepositoryError>;

    /// Marks the receipt as deleted; the cleanup job removes its file.
    ///
    /// # Errors
    ///
    /// See [`WriteError`].
    async fn delete(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError>;

    /// Up to `limit` receipts after `after`, by ID, whose file is to be
    /// removed: deleted ones, and those of deleted expenses and groups.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn to_purge(
        &self,
        after: Option<ReceiptId>,
        limit: usize,
    ) -> Result<Vec<(ReceiptId, String)>, RepositoryError>;

    /// Records that the receipt's file was removed.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn purged(&self, id: ReceiptId) -> Result<(), RepositoryError>;

    /// Those of `keys` that belong to a receipt whose file was not
    /// removed, deleted or not.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn known_keys(&self, keys: &[String]) -> Result<Vec<String>, RepositoryError>;
}
