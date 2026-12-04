//! Use case: delete an expense.

use std::sync::Arc;

use domain::{ExpenseId, GroupId, UserId};

use crate::ports::{ExpenseRepository, GroupRepository};
use crate::use_cases::GroupError;
use crate::use_cases::update_expense::expense_to_change;

pub struct DeleteExpense {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
}

impl DeleteExpense {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, expenses: Arc<dyn ExpenseRepository>) -> Self {
        Self { groups, expenses }
    }

    /// # Errors
    ///
    /// See [`expense_to_change`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: ExpenseId,
        version: i64,
    ) -> Result<(), GroupError> {
        expense_to_change(&self.groups, &self.expenses, user, group, id, version).await?;
        Ok(self.expenses.delete(group, id, version, user).await?)
    }
}

#[cfg(test)]
mod tests;
