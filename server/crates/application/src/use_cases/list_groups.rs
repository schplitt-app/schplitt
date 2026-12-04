//! Use case: the groups a user is a member of.

use std::sync::Arc;

use domain::UserId;

use crate::ports::{GroupRepository, GroupSummary};
use crate::use_cases::GroupError;

pub struct ListGroups {
    groups: Arc<dyn GroupRepository>,
}

impl ListGroups {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// # Errors
    ///
    /// [`GroupError::Storage`] if the groups cannot be loaded.
    pub async fn execute(&self, user: UserId) -> Result<Vec<GroupSummary>, GroupError> {
        Ok(self.groups.list_for_user(user).await?)
    }
}

#[cfg(test)]
mod tests;
