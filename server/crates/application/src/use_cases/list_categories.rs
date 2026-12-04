//! Use case: the categories a group's expenses can use.

use std::sync::Arc;

use domain::{Category, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{CategoryRepository, GroupRepository};
use crate::use_cases::GroupError;

pub struct ListCategories {
    groups: Arc<dyn GroupRepository>,
    categories: Arc<dyn CategoryRepository>,
}

impl ListCategories {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, categories: Arc<dyn CategoryRepository>) -> Self {
        Self { groups, categories }
    }

    /// The built-in categories, then the group's own by name.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`].
    pub async fn execute(&self, user: UserId, group: GroupId) -> Result<Vec<Category>, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.categories.list(group).await?)
    }
}

#[cfg(test)]
mod tests;
