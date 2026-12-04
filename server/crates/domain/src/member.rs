//! Group members and their identity.

use std::fmt;

use uuid::Uuid;

use crate::user::UserId;

/// Identifies a member of a group, either a linked user or a placeholder.
///
/// IDs are UUID version 7 and created outside the domain (server or offline client).
/// Their order is the tie-breaker in splits and settlements, so every client
/// computes the same result.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MemberId(Uuid);

impl MemberId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for MemberId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for MemberId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// What a member may do beyond the group's permissions (ADR 0004).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Role {
    /// Changes the group's settings and roles; may always do everything.
    Owner,
    Member,
}

/// A member of a group: a user with an account, or a placeholder for
/// someone without one (a name only).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Member {
    pub id: MemberId,
    /// `None` for a placeholder.
    pub user: Option<UserId>,
    /// The placeholder's name, or the user's name from the identity
    /// provider.
    pub display_name: String,
    /// Placeholders are always [`Role::Member`].
    pub role: Role,
    /// See [`Group::version`](crate::Group::version).
    pub version: i64,
}

impl Member {
    #[must_use]
    pub const fn is_placeholder(&self) -> bool {
        self.user.is_none()
    }

    #[must_use]
    pub fn is_owner(&self) -> bool {
        self.role == Role::Owner
    }
}
