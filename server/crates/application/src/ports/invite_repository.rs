//! Port: invites to groups (ADR 0004). The link holds a random token;
//! storage keeps only its hash.

use std::fmt;

use async_trait::async_trait;
use domain::{GroupId, Invite, InviteId, MemberId, NewInvite, User, UserId};

use crate::ports::{RepositoryError, WriteError};

/// The secret in an invite link. `Debug` hides it, so it cannot end up in
/// logs by accident.
#[derive(Clone, PartialEq, Eq)]
pub struct InviteToken(String);

impl InviteToken {
    #[must_use]
    pub fn new(token: String) -> Self {
        Self(token)
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

impl fmt::Debug for InviteToken {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("InviteToken(..)")
    }
}

/// A new invite with the token for its link; the token cannot be read
/// again later.
#[derive(Debug, Clone)]
pub struct CreatedInvite {
    pub invite: Invite,
    pub token: InviteToken,
}

/// The user's member after accepting an invite.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Membership {
    pub group: GroupId,
    pub member: MemberId,
    /// `false` if the user was already a member; then no use was counted.
    pub joined: bool,
}

#[derive(Debug, thiserror::Error)]
pub enum JoinError {
    /// The invite expired, was used up or revoked, or its placeholder was
    /// removed or taken, since it was read.
    #[error("the invite can no longer be used")]
    Unusable,
    /// A personal invite cannot make someone a placeholder who is or was a
    /// member of the group already.
    #[error("the user is or was a member of the group")]
    AlreadyMember,
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

/// A *live* invite has not expired, been used up or revoked, and its group
/// is not deleted. Whether its creator may still invite is the use cases'
/// decision (ADR 0004).
#[async_trait]
pub trait InviteRepository: Send + Sync {
    /// Creates the invite with a new random token.
    ///
    /// # Errors
    ///
    /// [`WriteError::NotFound`] if the group was deleted or the
    /// placeholder removed or taken, or [`WriteError::Storage`].
    async fn create(
        &self,
        group: GroupId,
        invite: &NewInvite,
        by: UserId,
    ) -> Result<CreatedInvite, WriteError>;

    /// The group's live invites, oldest first.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list_live(&self, group: GroupId) -> Result<Vec<Invite>, RepositoryError>;

    /// An invite of the group that was not revoked, even if it expired.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, group: GroupId, id: InviteId) -> Result<Option<Invite>, RepositoryError>;

    /// # Errors
    ///
    /// [`WriteError::NotFound`] if there is no such invite or it was
    /// revoked already, or [`WriteError::Storage`].
    async fn revoke(&self, group: GroupId, id: InviteId, by: UserId) -> Result<(), WriteError>;

    /// The live invite with this token.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find_live_by_token(&self, token: &str) -> Result<Option<Invite>, RepositoryError>;

    /// In one transaction: counts a use if the invite is still live, and
    /// adds the user to its group. A personal invite links the user to its
    /// placeholder; otherwise a user who left gets their old member back,
    /// as an ordinary member. A user who is a member already only gets
    /// their member back, and no use is counted.
    ///
    /// # Errors
    ///
    /// See [`JoinError`].
    async fn join(&self, invite: &Invite, user: &User) -> Result<Membership, JoinError>;
}
