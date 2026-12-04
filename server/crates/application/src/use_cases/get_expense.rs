//! Use case: one expense of a group.

use std::sync::Arc;

use domain::{Expense, ExpenseId, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{ExpenseRepository, GroupRepository};
use crate::use_cases::GroupError;

pub struct GetExpense {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
}

impl GetExpense {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, expenses: Arc<dyn ExpenseRepository>) -> Self {
        Self { groups, expenses }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group or expense does not exist or
    /// the user is not a member, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: ExpenseId,
    ) -> Result<Expense, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        self.expenses
            .find(group, id)
            .await?
            .ok_or(GroupError::NotFound)
    }
}

#[cfg(test)]
mod tests;
