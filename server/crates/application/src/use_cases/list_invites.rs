//! Use case: the invites of a group that still let people join.

use std::sync::Arc;

use domain::{GroupId, Invite, MemberId, UserId};

use crate::policies::{GroupAccess, invite_is_valid};
use crate::ports::{GroupRepository, GroupWithMembers, InviteRepository};
use crate::use_cases::GroupError;
use crate::use_cases::group_error::ensure;

/// An invite as the group's members see it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupInvite {
    pub invite: Invite,
    /// The creator's member in the group.
    pub created_by: MemberId,
}

impl GroupInvite {
    /// `None` if the creator is not a member of the group.
    pub(crate) fn of(invite: Invite, group: &GroupWithMembers) -> Option<Self> {
        let created_by = group.member_of_user(invite.created_by?)?.id;
        Some(Self { invite, created_by })
    }
}

pub struct ListInvites {
    groups: Arc<dyn GroupRepository>,
    invites: Arc<dyn InviteRepository>,
}

impl ListInvites {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, invites: Arc<dyn InviteRepository>) -> Self {
        Self { groups, invites }
    }

    /// Valid invites, oldest first.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`] if the user may
    /// not invite, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
    ) -> Result<Vec<GroupInvite>, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        ensure(access.can_invite())?;
        let invites = self.invites.list_live(group).await?;
        Ok(invites
            .into_iter()
            .filter(|invite| invite_is_valid(invite, &current))
            .filter_map(|invite| GroupInvite::of(invite, &current))
            .collect())
    }
}

#[cfg(test)]
mod tests;
