//! Use case: join a group through an invite link (ADR 0004).

use std::sync::Arc;

use domain::User;

use crate::ports::{GroupRepository, InviteRepository, JoinError, Membership};
use crate::use_cases::invite_error::find_valid;
use crate::use_cases::{InviteError, Limits};

pub struct AcceptInvite {
    groups: Arc<dyn GroupRepository>,
    invites: Arc<dyn InviteRepository>,
    limits: Limits,
}

impl AcceptInvite {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        invites: Arc<dyn InviteRepository>,
        limits: Limits,
    ) -> Self {
        Self {
            groups,
            invites,
            limits,
        }
    }

    /// Accepting again is harmless: members get their member back, and no
    /// use is counted.
    ///
    /// # Errors
    ///
    /// [`InviteError::Invalid`], [`InviteError::AlreadyMember`] for a
    /// personal invite to someone who is or was a member,
    /// [`InviteError::GroupFull`] if the group has as many members with an
    /// account as the server allows (or a general invite would add a member
    /// to a group with [`domain::Group::MAX_MEMBERS`]),
    /// [`InviteError::TooManyGroups`] if the user is in as many groups as
    /// the server allows, [`InviteError::Storage`].
    pub async fn execute(&self, user: &User, token: &str) -> Result<Membership, InviteError> {
        let (invite, group) = find_valid(&self.invites, &self.groups, token).await?;
        if let Some(me) = group.member_of_user(user.id) {
            if invite.placeholder.is_some() {
                return Err(InviteError::AlreadyMember);
            }
            return Ok(Membership {
                group: invite.group,
                member: me.id,
                joined: false,
            });
        }
        // Either way one more member has an account; a personal invite
        // hands a placeholder over and adds nobody to the total.
        if group.account_count() >= self.limits.members_with_account
            || (invite.placeholder.is_none() && group.is_full())
        {
            return Err(InviteError::GroupFull);
        }
        if self.limits.groups_per_user.is_some() {
            let mine = self.groups.list_for_user(user.id).await?.len();
            if !self.limits.allows_another_group(mine) {
                return Err(InviteError::TooManyGroups);
            }
        }
        self.invites
            .join(&invite, user)
            .await
            .map_err(|error| match error {
                JoinError::Unusable => InviteError::Invalid,
                JoinError::AlreadyMember => InviteError::AlreadyMember,
                JoinError::Storage(error) => InviteError::Storage(error),
            })
    }
}

#[cfg(test)]
mod tests;
