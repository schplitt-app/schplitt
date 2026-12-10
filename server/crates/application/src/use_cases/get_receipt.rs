//! Use case: a receipt with its file; every member may see it (ADR 0006).

use std::sync::Arc;

use bytes::Bytes;
use domain::{ExpenseId, GroupId, Receipt, ReceiptId, UserId};

use crate::ports::{
    ExpenseRepository, GroupRepository, ReceiptRepository, ReceiptStorage, RepositoryError,
};
use crate::use_cases::GroupError;
use crate::use_cases::add_receipt::{receipt_expense, thumbnail_key};

pub struct GetReceipt {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    receipts: Arc<dyn ReceiptRepository>,
    storage: Arc<dyn ReceiptStorage>,
}

impl GetReceipt {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        expenses: Arc<dyn ExpenseRepository>,
        receipts: Arc<dyn ReceiptRepository>,
        storage: Arc<dyn ReceiptStorage>,
    ) -> Self {
        Self {
            groups,
            expenses,
            receipts,
            storage,
        }
    }

    /// # Errors
    ///
    /// See [`receipt_expense`]; [`GroupError::NotFound`] also if the
    /// receipt does not exist or was deleted; [`GroupError::Storage`] if
    /// its file is missing.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
    ) -> Result<(Receipt, Bytes), GroupError> {
        receipt_expense(&self.groups, &self.expenses, user, group, expense).await?;
        let stored = self
            .receipts
            .find(group, expense, id)
            .await?
            .ok_or(GroupError::NotFound)?;
        let content = self
            .storage
            .get(&stored.storage_key)
            .await?
            .ok_or_else(|| RepositoryError("the file of a stored receipt is missing".into()))?;
        Ok((stored.receipt, content))
    }

    /// The receipt's thumbnail, a JPEG; `None` if it has none (HEIC, PDF,
    /// receipts from before thumbnails, or a photo the server could not
    /// draw).
    ///
    /// # Errors
    ///
    /// As [`GetReceipt::execute`].
    pub async fn thumbnail(
        &self,
        user: UserId,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
    ) -> Result<Option<Bytes>, GroupError> {
        receipt_expense(&self.groups, &self.expenses, user, group, expense).await?;
        let stored = self
            .receipts
            .find(group, expense, id)
            .await?
            .ok_or(GroupError::NotFound)?;
        Ok(self
            .storage
            .get(&thumbnail_key(&stored.storage_key))
            .await?)
    }
}

#[cfg(test)]
mod tests;
