//! Invites: links that let people join a group (ADR 0004). A link names a
//! secret token; whoever holds it may join until the invite expires, is
//! used up or revoked.

use std::fmt;

use chrono::{DateTime, Utc};
use uuid::Uuid;

use crate::group::GroupId;
use crate::member::MemberId;
use crate::user::UserId;

/// Identifies an invite. IDs are UUID version 7.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InviteId(Uuid);

impl InviteId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for InviteId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for InviteId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum InviteLimitError {
    #[error("an invite lasts 1 to 720 hours")]
    Lifetime,
    #[error("an invite can be used 1 to 1000 times")]
    MaxUses,
}

/// How long an invite can be used: 1 hour to 30 days, 7 days unless
/// chosen otherwise. Links that never expire would stay valid forever in
/// old chats.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct InviteLifetime(u32);

impl InviteLifetime {
    pub const MIN_HOURS: u32 = 1;
    pub const MAX_HOURS: u32 = 30 * 24;

    /// # Errors
    ///
    /// [`InviteLimitError::Lifetime`] outside 1 to 720 hours.
    pub const fn from_hours(hours: u32) -> Result<Self, InviteLimitError> {
        if hours < Self::MIN_HOURS || hours > Self::MAX_HOURS {
            return Err(InviteLimitError::Lifetime);
        }
        Ok(Self(hours))
    }

    #[must_use]
    pub const fn hours(self) -> u32 {
        self.0
    }
}

impl Default for InviteLifetime {
    /// One week.
    fn default() -> Self {
        Self(7 * 24)
    }
}

/// How often an invite can be used: 1 to 1000 times.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct MaxUses(u32);

impl MaxUses {
    pub const LIMIT: u32 = 1000;
    pub const ONCE: Self = Self(1);

    /// # Errors
    ///
    /// [`InviteLimitError::MaxUses`] outside 1 to 1000.
    pub const fn new(count: u32) -> Result<Self, InviteLimitError> {
        if count == 0 || count > Self::LIMIT {
            return Err(InviteLimitError::MaxUses);
        }
        Ok(Self(count))
    }

    #[must_use]
    pub const fn get(self) -> u32 {
        self.0
    }
}

/// An invite to create.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NewInvite {
    lifetime: InviteLifetime,
    max_uses: Option<MaxUses>,
    placeholder: Option<MemberId>,
}

impl NewInvite {
    /// A link anyone who gets it can use; `None` allows any number of
    /// uses until it expires.
    #[must_use]
    pub const fn for_anyone(lifetime: InviteLifetime, max_uses: Option<MaxUses>) -> Self {
        Self {
            lifetime,
            max_uses,
            placeholder: None,
        }
    }

    /// A personal link: whoever accepts it becomes the placeholder, so it
    /// can only be used once.
    #[must_use]
    pub const fn for_placeholder(lifetime: InviteLifetime, placeholder: MemberId) -> Self {
        Self {
            lifetime,
            max_uses: Some(MaxUses::ONCE),
            placeholder: Some(placeholder),
        }
    }

    #[must_use]
    pub const fn lifetime(&self) -> InviteLifetime {
        self.lifetime
    }

    #[must_use]
    pub const fn max_uses(&self) -> Option<MaxUses> {
        self.max_uses
    }

    #[must_use]
    pub const fn placeholder(&self) -> Option<MemberId> {
        self.placeholder
    }
}

/// A stored invite. Its token is only known when it is created.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Invite {
    pub id: InviteId,
    pub group: GroupId,
    /// `None` once the creator's account is deleted.
    pub created_by: Option<UserId>,
    /// Set for a personal invite for this placeholder.
    pub placeholder: Option<MemberId>,
    /// `None`: any number of uses until it expires.
    pub max_uses: Option<MaxUses>,
    pub uses: u32,
    pub created_at: DateTime<Utc>,
    pub expires_at: DateTime<Utc>,
}

impl Invite {
    /// Most live invites a group may have at once, so nobody fills the
    /// table with links; revoked, used up and expired ones do not count.
    pub const MAX_LIVE_PER_GROUP: usize = 50;
}

#[cfg(test)]
mod tests;
