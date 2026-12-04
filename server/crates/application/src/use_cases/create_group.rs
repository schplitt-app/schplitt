//! Use case: create a group; its creator becomes the first owner.

use std::sync::Arc;

use domain::User;

use crate::ports::{GroupRepository, NewGroup};
use crate::use_cases::{GroupDetails, GroupError, Limits};

pub struct CreateGroup {
    groups: Arc<dyn GroupRepository>,
    limits: Limits,
}

impl CreateGroup {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, limits: Limits) -> Self {
        Self { groups, limits }
    }

    /// # Errors
    ///
    /// [`GroupError::TooManyGroups`] if the user is in as many groups as
    /// the server allows, [`GroupError::IdTaken`] if a chosen group or
    /// member ID exists or existed, [`GroupError::Storage`] if the group
    /// cannot be stored.
    pub async fn execute(&self, user: &User, group: &NewGroup) -> Result<GroupDetails, GroupError> {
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
        let created = self.groups.create(group, user).await?;
        GroupDetails::for_user(user.id, created, Vec::new())
    }
}

#[cfg(test)]
mod tests;
