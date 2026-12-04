//! Use case: delete a receipt; its file goes with the next cleanup
//! (ADR 0006).

use std::sync::Arc;

use domain::{ExpenseId, GroupId, ReceiptId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{ExpenseRepository, GroupRepository, ReceiptRepository};
use crate::use_cases::GroupError;
use crate::use_cases::add_receipt::receipt_expense;
use crate::use_cases::group_error::{ensure, ensure_version};

pub struct DeleteReceipt {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    receipts: Arc<dyn ReceiptRepository>,
}

impl DeleteReceipt {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        expenses: Arc<dyn ExpenseRepository>,
        receipts: Arc<dyn ReceiptRepository>,
    ) -> Self {
        Self {
            groups,
            expenses,
            receipts,
        }
    }

    /// Whoever may change the expense may delete its receipts.
    ///
    /// # Errors
    ///
    /// See [`receipt_expense`]; [`GroupError::NotFound`] also if the
    /// receipt does not exist or was deleted, [`GroupError::Forbidden`],
    /// [`GroupError::VersionConflict`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
        version: i64,
    ) -> Result<(), GroupError> {
        let (current, found) =
            receipt_expense(&self.groups, &self.expenses, user, group, expense).await?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let stored = self
            .receipts
            .find(group, expense, id)
            .await?
            .ok_or(GroupError::NotFound)?;
        ensure(access.can_change_expense(&found))?;
        ensure_version(stored.receipt.version, version)?;
        Ok(self
            .receipts
            .delete(group, expense, id, version, user)
            .await?)
    }
}

#[cfg(test)]
mod tests;
