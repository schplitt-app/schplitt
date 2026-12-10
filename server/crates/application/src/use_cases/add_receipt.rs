//! Use case: attach a receipt to an expense (ADR 0006).

use std::sync::Arc;

use bytes::Bytes;
use chrono::TimeDelta;
use domain::{ContentHash, Expense, ExpenseId, GroupId, Receipt, ReceiptId, ReceiptType, UserId};
use sha2::{Digest, Sha256};

use crate::policies::GroupAccess;
use crate::ports::{
    ExpenseRepository, GroupRepository, NewReceipt, ReceiptRepository, ReceiptStorage,
    ThumbnailMaker, WriteError,
};
use crate::use_cases::GroupError;
use crate::use_cases::group_error::ensure;

/// The largest receipt the server takes unless configured otherwise:
/// 10 MiB.
pub const DEFAULT_MAX_RECEIPT_BYTES: u64 = 10 * 1024 * 1024;

/// How many receipts a user may add within an hour unless configured
/// otherwise.
pub const DEFAULT_RECEIPT_UPLOADS_PER_HOUR: usize = 50;

/// Where the files of all receipts are kept in the storage.
pub(crate) const RECEIPT_FOLDER: &str = "receipts/";

/// A receipt's thumbnail lies next to its file, under the file's key
/// with this added.
const THUMBNAIL_SUFFIX: &str = ".thumbnail.jpg";

/// The key of the thumbnail of the receipt whose file has `storage_key`.
pub(crate) fn thumbnail_key(storage_key: &str) -> String {
    format!("{storage_key}{THUMBNAIL_SUFFIX}")
}

/// The key of the file a thumbnail belongs to; `None` if `key` is no
/// thumbnail's.
pub(crate) fn file_of_thumbnail(key: &str) -> Option<&str> {
    key.strip_suffix(THUMBNAIL_SUFFIX)
}

pub struct AddReceipt {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    receipts: Arc<dyn ReceiptRepository>,
    storage: Arc<dyn ReceiptStorage>,
    max_bytes: u64,
    /// `None` sets no limit.
    uploads_per_hour: Option<usize>,
    /// `None` stores no thumbnails.
    thumbnails: Option<Arc<dyn ThumbnailMaker>>,
}

/// A receipt that was added, or that was there already.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AddedReceipt {
    pub receipt: Receipt,
    /// `false` if the same upload came before.
    pub created: bool,
}

impl AddReceipt {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        expenses: Arc<dyn ExpenseRepository>,
        receipts: Arc<dyn ReceiptRepository>,
        storage: Arc<dyn ReceiptStorage>,
        max_bytes: u64,
    ) -> Self {
        Self {
            groups,
            expenses,
            receipts,
            storage,
            max_bytes,
            uploads_per_hour: None,
            thumbnails: None,
        }
    }

    /// Stores a thumbnail next to each photo it can draw.
    #[must_use]
    pub fn with_thumbnails(mut self, maker: Arc<dyn ThumbnailMaker>) -> Self {
        self.thumbnails = Some(maker);
        self
    }

    /// Lets a user add at most this many receipts within an hour, deleted
    /// ones included, so nobody fills the storage by uploading and
    /// deleting. `None` sets no limit.
    #[must_use]
    pub const fn with_uploads_per_hour(mut self, limit: Option<usize>) -> Self {
        self.uploads_per_hour = limit;
        self
    }

    /// The largest receipt this takes, in bytes.
    #[must_use]
    pub const fn max_bytes(&self) -> u64 {
        self.max_bytes
    }

    /// How many receipts a user may add within an hour; `None` if any
    /// number.
    #[must_use]
    pub const fn uploads_per_hour(&self) -> Option<usize> {
        self.uploads_per_hour
    }

    /// Whether the user may add receipts to the expense. Checking this
    /// before reading an upload spares reading files nobody may store;
    /// [`AddReceipt::execute`] checks again.
    ///
    /// # Errors
    ///
    /// See [`receipt_expense`]; [`GroupError::Forbidden`] if the user may
    /// not change the expense.
    pub async fn authorize(
        &self,
        user: UserId,
        group: GroupId,
        expense: ExpenseId,
    ) -> Result<(), GroupError> {
        let (current, found) =
            receipt_expense(&self.groups, &self.expenses, user, group, expense).await?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        ensure(access.can_change_expense(&found))
    }

    /// Stores the file, then the receipt. The same upload sent again, with
    /// the same ID and content, returns the receipt stored before.
    ///
    /// # Errors
    ///
    /// See [`receipt_expense`]; [`GroupError::Forbidden`] if the user may
    /// not change the expense, [`GroupError::ReceiptTooLarge`],
    /// [`GroupError::NotAReceipt`], [`GroupError::IdTaken`] if another
    /// receipt has the ID, [`GroupError::TooManyReceipts`],
    /// [`GroupError::TooManyUploads`]. The same upload sent again counts
    /// against no limit.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
        content: Bytes,
    ) -> Result<AddedReceipt, GroupError> {
        self.authorize(user, group, expense).await?;
        let size = u64::try_from(content.len()).map_err(|_| GroupError::ReceiptTooLarge)?;
        if size > self.max_bytes {
            return Err(GroupError::ReceiptTooLarge);
        }
        let kind = ReceiptType::of(&content).ok_or(GroupError::NotAReceipt)?;
        let hash = ContentHash(Sha256::digest(&content).into());
        if let Some(added) = self.added_before(group, expense, id, hash).await? {
            return Ok(added);
        }
        // Uploads at the same moment may pass the limit by a few, like
        // other limits checked before the write.
        if let Some(limit) = self.uploads_per_hour
            && let Some(wait) = self
                .receipts
                .upload_wait(user, TimeDelta::hours(1), limit)
                .await?
        {
            return Err(GroupError::TooManyUploads(wait));
        }
        // Spares uploading a file that cannot be kept; the repository
        // enforces the limit.
        if self.receipts.list(group, expense).await?.len() >= Receipt::MAX_PER_EXPENSE {
            return Err(GroupError::TooManyReceipts);
        }
        // The key holds the hash, so a different file for a taken ID never
        // replaces the stored one.
        let storage_key = format!("{RECEIPT_FOLDER}{group}/{expense}/{id}/{hash}");
        self.storage.put(&storage_key, content.clone()).await?;
        self.store_thumbnail(kind, &storage_key, content).await;
        let new = NewReceipt {
            id,
            kind,
            size,
            hash,
            storage_key,
        };
        match self.receipts.add(group, expense, &new, user).await {
            Ok(receipt) => Ok(AddedReceipt {
                receipt,
                created: true,
            }),
            // The same upload, sent twice at once.
            Err(WriteError::IdTaken) => match self.added_before(group, expense, id, hash).await? {
                Some(added) => Ok(added),
                None => Err(self.forget(&new.storage_key, GroupError::IdTaken).await),
            },
            // The same upload sent at the same time may have taken the last
            // place, and own the file; otherwise no receipt has it.
            Err(error @ (WriteError::NotFound | WriteError::TooManyReceipts)) => {
                match self.added_before(group, expense, id, hash).await? {
                    Some(added) => Ok(added),
                    None => Err(self.forget(&new.storage_key, error.into()).await),
                }
            }
            // The same upload sent at the same time may have stored its
            // receipt with this file; keep it.
            Err(error) => Err(error.into()),
        }
    }

    /// The receipt if this upload came before; [`GroupError::IdTaken`] if
    /// the ID belongs to another file.
    async fn added_before(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
        hash: ContentHash,
    ) -> Result<Option<AddedReceipt>, GroupError> {
        match self.receipts.find(group, expense, id).await? {
            Some(stored) if stored.receipt.hash == hash => Ok(Some(AddedReceipt {
                receipt: stored.receipt,
                created: false,
            })),
            Some(_) => Err(GroupError::IdTaken),
            None => Ok(None),
        }
    }

    /// Stores the photo's thumbnail if the maker draws one. A receipt
    /// whose thumbnail is missing still works: clients then show the file.
    async fn store_thumbnail(&self, kind: ReceiptType, storage_key: &str, content: Bytes) {
        let Some(maker) = &self.thumbnails else {
            return;
        };
        let Some(thumbnail) = maker.make(kind, content).await else {
            return;
        };
        if let Err(error) = self
            .storage
            .put(&thumbnail_key(storage_key), thumbnail)
            .await
        {
            tracing::warn!(error = ?error, "cannot store a receipt's thumbnail");
        }
    }

    /// Removes a file no receipt has, with its thumbnail, and returns
    /// `error`. A file left behind only takes space until the daily sweep.
    async fn forget(&self, key: &str, error: GroupError) -> GroupError {
        for key in [thumbnail_key(key), key.to_owned()] {
            if let Err(failed) = self.storage.delete(&key).await {
                tracing::warn!(error = ?failed, "cannot remove the file of a receipt not stored");
            }
        }
        error
    }
}

/// The group, if the user is a member, and its expense.
///
/// # Errors
///
/// [`GroupError::NotFound`] if the group or expense does not exist or the
/// user is not a member, [`GroupError::Storage`].
pub(crate) async fn receipt_expense(
    groups: &Arc<dyn GroupRepository>,
    expenses: &Arc<dyn ExpenseRepository>,
    user: UserId,
    group: GroupId,
    expense: ExpenseId,
) -> Result<(crate::ports::GroupWithMembers, Expense), GroupError> {
    let current = groups.find(group).await?.ok_or(GroupError::NotFound)?;
    GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
    let found = expenses
        .find(group, expense)
        .await?
        .ok_or(GroupError::NotFound)?;
    Ok((current, found))
}

#[cfg(test)]
mod tests;
