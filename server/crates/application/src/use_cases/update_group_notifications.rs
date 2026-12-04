//! Use case: mute or unmute a group on all of the user's devices
//! (ADR 0008).

use std::sync::Arc;

use domain::{GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, MutedGroupRepository};
use crate::use_cases::GroupError;

pub struct UpdateGroupNotifications {
    groups: Arc<dyn GroupRepository>,
    muted: Arc<dyn MutedGroupRepository>,
}

impl UpdateGroupNotifications {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, muted: Arc<dyn MutedGroupRepository>) -> Self {
        Self { groups, muted }
    }

    /// Every member decides for themselves, whatever their role.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        muted: bool,
    ) -> Result<(), GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.muted.set_muted(group, access.me().id, muted).await?)
    }
}

#[cfg(test)]
mod tests;
