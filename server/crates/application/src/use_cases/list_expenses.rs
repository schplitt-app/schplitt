//! Use case: a group's expenses, page by page.

use std::sync::Arc;

use domain::{ExpenseId, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{ExpensePage, ExpenseRepository, GroupRepository, PageCursor, PageSize};
use crate::use_cases::GroupError;

pub struct ListExpenses {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
}

impl ListExpenses {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, expenses: Arc<dyn ExpenseRepository>) -> Self {
        Self { groups, expenses }
    }

    /// Up to `size` expenses, newest first, starting after `after`.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        after: Option<PageCursor<ExpenseId>>,
        size: PageSize,
    ) -> Result<ExpensePage, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.expenses.list(group, after, size.get()).await?)
    }
}

#[cfg(test)]
mod tests;
