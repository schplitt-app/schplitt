//! Use case: add a category of the group's own. Every member may
//! (ADR 0005).

use std::sync::Arc;

use domain::{Category, CategoryIcon, CategoryId, CategoryName, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{CategoryRepository, GroupRepository};
use crate::use_cases::GroupError;

pub struct AddCategory {
    groups: Arc<dyn GroupRepository>,
    categories: Arc<dyn CategoryRepository>,
}

impl AddCategory {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, categories: Arc<dyn CategoryRepository>) -> Self {
        Self { groups, categories }
    }

    /// `id` is one a client chose, else the category gets a new one.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::CategoryNameTaken`] if
    /// another category of the group has the name, ignoring case,
    /// [`GroupError::IdTaken`], [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: Option<CategoryId>,
        name: &CategoryName,
        icon: Option<&CategoryIcon>,
    ) -> Result<Category, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.categories.add(group, id, name, icon, user).await?)
    }
}

#[cfg(test)]
mod tests;
