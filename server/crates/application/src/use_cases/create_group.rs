//! Use case: create a group; its creator becomes the first owner. It
//! starts with the host's categories in the creator's language, or with
//! those a client made offline (ADR 0005).

use std::sync::Arc;

use domain::{CategoryTemplates, User};

use crate::ports::{GroupRepository, NewCategory, NewGroup};
use crate::use_cases::{GroupDetails, GroupError, Limits};

pub struct CreateGroup {
    groups: Arc<dyn GroupRepository>,
    limits: Limits,
    templates: Arc<CategoryTemplates>,
}

impl CreateGroup {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        limits: Limits,
        templates: Arc<CategoryTemplates>,
    ) -> Self {
        Self {
            groups,
            limits,
            templates,
        }
    }

    /// `group.categories` are left as given if `own_categories`; otherwise
    /// the group gets the host's templates.
    ///
    /// # Errors
    ///
    /// [`GroupError::CategoryNameTaken`] if two of the given categories
    /// have the same name, ignoring case, [`GroupError::TooManyGroups`] if the user is in as many groups as
    /// the server allows, [`GroupError::IdTaken`] if a chosen group or
    /// member ID exists or existed, [`GroupError::Storage`] if the group
    /// cannot be stored.
    pub async fn execute(
        &self,
        user: &User,
        group: &NewGroup,
        own_categories: bool,
    ) -> Result<GroupDetails, GroupError> {
        if self.limits.groups_per_user.is_some() {
            let mine = self.groups.list_for_user(user.id).await?;
            // Uploading a group made offline again (ADR 0007) is no new
            // group; it ends with IdTaken as before.
            let again = group
                .id
                .is_some_and(|id| mine.iter().any(|summary| summary.group.id == id));
            if !again && !self.limits.allows_another_group(mine.len()) {
                return Err(GroupError::TooManyGroups);
            }
        }
        let mut names = std::collections::HashSet::new();
        if !group
            .categories
            .iter()
            .all(|category| names.insert(category.name.as_str().to_lowercase()))
        {
            return Err(GroupError::CategoryNameTaken);
        }
        let mut group = group.clone();
        if !own_categories {
            group.categories = self
                .templates
                .for_locale(&user.locale)
                .into_iter()
                .map(|(template, name)| NewCategory {
                    id: None,
                    name,
                    icon: template.icon.clone(),
                    template: Some(template.key.clone()),
                })
                .collect();
        }
        let created = self.groups.create(&group, user).await?;
        GroupDetails::for_user(user.id, created, Vec::new())
    }
}

#[cfg(test)]
mod tests;
