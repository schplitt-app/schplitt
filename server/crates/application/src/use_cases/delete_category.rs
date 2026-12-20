//! Use case: delete a category, the group's own or a built-in one, for the
//! group. Its expenses keep no category (ADR 0005).

use std::sync::Arc;

use domain::{Category, CategoryId, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{CategoryRepository, GroupRepository};
use crate::use_cases::GroupError;
use crate::use_cases::group_error::ensure;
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
    /// See [`category_to_change`], and for a built-in category
    /// [`built_in_to_change`]: it has only one version, so `version` does
    /// not matter, and deleting it again succeeds.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: CategoryId,
        version: i64,
    ) -> Result<(), GroupError> {
        if built_in_to_change(&self.groups, &self.categories, user, group, id)
            .await?
            .is_some()
        {
            return Ok(self.categories.delete_built_in(group, id, user).await?);
        }
        category_to_change(&self.groups, &self.categories, user, group, id, version).await?;
        Ok(self.categories.delete(group, id, version, user).await?)
    }
}

/// The built-in category with this ID, if the user may delete and restore
/// it for the group; `None` if there is no built-in one.
///
/// # Errors
///
/// [`GroupError::NotFound`] if the group does not exist or the user is not
/// a member, [`GroupError::Forbidden`] if they may not change it,
/// [`GroupError::Storage`].
pub(crate) async fn built_in_to_change(
    groups: &Arc<dyn GroupRepository>,
    categories: &Arc<dyn CategoryRepository>,
    user: UserId,
    group: GroupId,
    id: CategoryId,
) -> Result<Option<Category>, GroupError> {
    let current = groups.find(group).await?.ok_or(GroupError::NotFound)?;
    let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
    let category = categories.find_built_in(id).await?;
    if category.is_some() {
        ensure(access.can_change_built_in_categories())?;
    }
    Ok(category)
}

#[cfg(test)]
mod tests;
