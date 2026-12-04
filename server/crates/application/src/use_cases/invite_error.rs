//! Why previewing or accepting an invite did not succeed.

use std::sync::Arc;

use domain::Invite;

use crate::policies::invite_is_valid;
use crate::ports::{GroupRepository, GroupWithMembers, InviteRepository, RepositoryError};

#[derive(Debug, thiserror::Error)]
pub enum InviteError {
    /// No such invite, or it expired, was used up or revoked, its group was
    /// deleted, its creator may no longer invite, or its placeholder is
    /// gone. The cases are not told apart.
    #[error("the invite is not valid")]
    Invalid,
    /// A personal invite cannot make someone a placeholder who is or was a
    /// member of the group already.
    #[error("the user is or was a member of the group")]
    AlreadyMember,
    /// The group has as many members with an account as the server allows,
    /// or as many members in all as a group may have
    /// ([`crate::use_cases::Limits`], [`domain::Group::MAX_MEMBERS`]).
    #[error("the group is full")]
    GroupFull,
    /// The user is in as many groups as the server allows.
    #[error("too many groups")]
    TooManyGroups,
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

/// The valid invite with this token and its group.
pub(crate) async fn find_valid(
    invites: &Arc<dyn InviteRepository>,
    groups: &Arc<dyn GroupRepository>,
    token: &str,
) -> Result<(Invite, GroupWithMembers), InviteError> {
    let invite = invites
        .find_live_by_token(token)
        .await?
        .ok_or(InviteError::Invalid)?;
    let group = groups
        .find(invite.group)
        .await?
        .ok_or(InviteError::Invalid)?;
    if !invite_is_valid(&invite, &group) {
        return Err(InviteError::Invalid);
    }
    Ok((invite, group))
}
