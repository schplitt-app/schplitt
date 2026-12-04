//! Use case: create an invite link, for anyone or for one placeholder.

use std::sync::Arc;

use domain::{GroupId, Invite, Member, NewInvite, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, InviteRepository, InviteToken};
use crate::use_cases::group_error::ensure;
use crate::use_cases::{GroupError, GroupInvite};

pub struct CreateInvite {
    groups: Arc<dyn GroupRepository>,
    invites: Arc<dyn InviteRepository>,
}

impl CreateInvite {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, invites: Arc<dyn InviteRepository>) -> Self {
        Self { groups, invites }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`] if the user may
    /// not invite, or for a personal invite may not also manage members,
    /// [`GroupError::NotAPlaceholder`] if a personal invite
    /// names a member who is not a placeholder of the group,
    /// [`GroupError::TooManyInvites`], [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        invite: &NewInvite,
    ) -> Result<(GroupInvite, InviteToken), GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        ensure(access.can_invite())?;
        if let Some(placeholder) = invite.placeholder() {
            ensure(access.can_invite_for_placeholders())?;
            let is_placeholder = current
                .member(placeholder)
                .is_some_and(Member::is_placeholder);
            if !is_placeholder {
                return Err(GroupError::NotAPlaceholder);
            }
        }
        // Checked before the write: two invites created at the same moment
        // can pass the limit by one.
        if self.invites.list_live(group).await?.len() >= Invite::MAX_LIVE_PER_GROUP {
            return Err(GroupError::TooManyInvites);
        }
        let created = self.invites.create(group, invite, user).await?;
        let invite = GroupInvite {
            invite: created.invite,
            created_by: access.me().id,
        };
        Ok((invite, created.token))
    }
}

#[cfg(test)]
mod tests;
