//! Port: the groups members muted, on all of their devices (ADR 0008).

use async_trait::async_trait;
use domain::{GroupId, MemberId};

use crate::ports::RepositoryError;

#[async_trait]
pub trait MutedGroupRepository: Send + Sync {
    /// Whether the member muted the group.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn is_muted(&self, group: GroupId, member: MemberId) -> Result<bool, RepositoryError>;

    /// Mutes the group for the member, or unmutes it; doing it twice
    /// changes nothing.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn set_muted(
        &self,
        group: GroupId,
        member: MemberId,
        muted: bool,
    ) -> Result<(), RepositoryError>;
}
