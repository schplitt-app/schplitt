//! Use case: rename a category of the group's own, or change its icon.

use std::sync::Arc;

use domain::{Category, CategoryIcon, CategoryId, CategoryKind, CategoryName, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{CategoryRepository, GroupRepository};
use crate::use_cases::GroupError;
use crate::use_cases::group_error::{ensure, ensure_version};

pub struct RenameCategory {
    groups: Arc<dyn GroupRepository>,
    categories: Arc<dyn CategoryRepository>,
}

impl RenameCategory {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, categories: Arc<dyn CategoryRepository>) -> Self {
        Self { groups, categories }
    }

    /// # Errors
    ///
    /// See [`category_to_change`]; also [`GroupError::CategoryNameTaken`] if
    /// another category of the group has the name, ignoring case. Without
    /// `icon` the category keeps its icon.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: CategoryId,
        version: i64,
        name: &CategoryName,
        icon: Option<&CategoryIcon>,
    ) -> Result<Category, GroupError> {
        let current =
            category_to_change(&self.groups, &self.categories, user, group, id, version).await?;
        let unchanged = matches!(
            &current.kind,
            CategoryKind::Custom { name: stored, icon: kept }
                if stored == name && (icon.is_none() || icon == kept.as_ref())
        );
        if unchanged {
            return Ok(current);
        }
        Ok(self
            .categories
            .rename(group, id, version, name, icon, user)
            .await?)
    }
}

/// The group's own category that the user may change, if the request is
/// based on its current version.
///
/// # Errors
///
/// [`GroupError::NotFound`] if the group or category does not exist or
/// the user is not a member, [`GroupError::BuiltInCategory`],
/// [`GroupError::Forbidden`] if the user may not change it,
/// [`GroupError::VersionConflict`], [`GroupError::Storage`].
pub(crate) async fn category_to_change(
    groups: &Arc<dyn GroupRepository>,
    categories: &Arc<dyn CategoryRepository>,
    user: UserId,
    group: GroupId,
    id: CategoryId,
    version: i64,
) -> Result<Category, GroupError> {
    let current = groups.find(group).await?.ok_or(GroupError::NotFound)?;
    let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
    let category = categories
        .find(group, id)
        .await?
        .ok_or(GroupError::NotFound)?;
    if category.is_built_in() {
        return Err(GroupError::BuiltInCategory);
    }
    ensure(access.can_change_category(&category))?;
    ensure_version(category.version, version)?;
    Ok(category)
}

#[cfg(test)]
mod tests;
