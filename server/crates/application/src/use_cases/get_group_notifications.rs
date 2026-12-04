//! Use case: whether the user muted a group (ADR 0008).

use std::sync::Arc;

use domain::{GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, MutedGroupRepository};
use crate::use_cases::GroupError;

pub struct GetGroupNotifications {
    groups: Arc<dyn GroupRepository>,
    muted: Arc<dyn MutedGroupRepository>,
}

impl GetGroupNotifications {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, muted: Arc<dyn MutedGroupRepository>) -> Self {
        Self { groups, muted }
    }

    /// `true` if the user's member muted the group.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`] if the storage fails.
    pub async fn execute(&self, user: UserId, group: GroupId) -> Result<bool, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.muted.is_muted(group, access.me().id).await?)
    }
}
