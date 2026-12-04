//! Use case: delete a category of the group's own. Its expenses keep no
//! category (ADR 0005).

use std::sync::Arc;

use domain::{CategoryId, GroupId, UserId};

use crate::ports::{CategoryRepository, GroupRepository};
use crate::use_cases::GroupError;
use crate::use_cases::rename_category::category_to_change;

pub struct DeleteCategory {
    groups: Arc<dyn GroupRepository>,
    categories: Arc<dyn CategoryRepository>,
}

impl DeleteCategory {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, categories: Arc<dyn CategoryRepository>) -> Self {
        Self { groups, categories }
    }

    /// # Errors
    ///
    /// See [`category_to_change`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: CategoryId,
        version: i64,
    ) -> Result<(), GroupError> {
        category_to_change(&self.groups, &self.categories, user, group, id, version).await?;
        Ok(self.categories.delete(group, id, version, user).await?)
    }
}

#[cfg(test)]
mod tests;
