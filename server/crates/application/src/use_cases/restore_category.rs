//! Use case: bring back a built-in category the group deleted. Expenses
//! that lost it stay without one (ADR 0005).

use std::sync::Arc;

use domain::{Category, CategoryId, GroupId, UserId};

use crate::ports::{CategoryRepository, GroupRepository};
use crate::use_cases::GroupError;
use crate::use_cases::delete_category::built_in_to_change;

pub struct RestoreCategory {
    groups: Arc<dyn GroupRepository>,
    categories: Arc<dyn CategoryRepository>,
}

impl RestoreCategory {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, categories: Arc<dyn CategoryRepository>) -> Self {
        Self { groups, categories }
    }

    /// Restoring a category that is not deleted succeeds too.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] also for a group's own category, which
    /// cannot come back; else see [`built_in_to_change`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: CategoryId,
    ) -> Result<Category, GroupError> {
        let category = built_in_to_change(&self.groups, &self.categories, user, group, id)
            .await?
            .ok_or(GroupError::NotFound)?;
        self.categories.restore_built_in(group, id, user).await?;
        Ok(category)
    }
}

#[cfg(test)]
mod tests;
