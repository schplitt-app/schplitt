//! Use case: revoke an invite, so its link no longer works.

use std::sync::Arc;

use domain::{GroupId, InviteId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, InviteRepository};
use crate::use_cases::GroupError;
use crate::use_cases::group_error::ensure;

pub struct RevokeInvite {
    groups: Arc<dyn GroupRepository>,
    invites: Arc<dyn InviteRepository>,
}

impl RevokeInvite {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, invites: Arc<dyn InviteRepository>) -> Self {
        Self { groups, invites }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`] also if the invite was revoked already,
    /// [`GroupError::Forbidden`] if a member revokes someone else's invite,
    /// [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        invite: InviteId,
    ) -> Result<(), GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let target = self
            .invites
            .find(group, invite)
            .await?
            .ok_or(GroupError::NotFound)?;
        ensure(access.can_revoke(&target))?;
        Ok(self.invites.revoke(group, invite, user).await?)
    }
}

#[cfg(test)]
mod tests;
