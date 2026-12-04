//! Use case: the receipts of an expense; every member sees them
//! (ADR 0006).

use std::sync::Arc;

use domain::{ExpenseId, GroupId, Receipt, UserId};

use crate::ports::{ExpenseRepository, GroupRepository, ReceiptRepository};
use crate::use_cases::GroupError;
use crate::use_cases::add_receipt::receipt_expense;

pub struct ListReceipts {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    receipts: Arc<dyn ReceiptRepository>,
}

impl ListReceipts {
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

    /// Oldest first.
    ///
    /// # Errors
    ///
    /// See [`receipt_expense`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        expense: ExpenseId,
    ) -> Result<Vec<Receipt>, GroupError> {
        receipt_expense(&self.groups, &self.expenses, user, group, expense).await?;
        Ok(self.receipts.list(group, expense).await?)
    }
}

#[cfg(test)]
mod tests;
