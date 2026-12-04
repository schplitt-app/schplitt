//! Port: the mutations a client pushed that were applied, so that one sent
//! again is not applied twice (ADR 0007).

use async_trait::async_trait;
use domain::UserId;
use uuid::Uuid;

use crate::ports::RepositoryError;

/// The ID a client gave a change in its outbox.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MutationId(Uuid);

impl MutationId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

/// Mutation IDs are scoped to the user who sent them.
#[async_trait]
pub trait ProcessedMutationRepository: Send + Sync {
    /// Waits until no other request handles the mutation, then holds it
    /// until the claim is recorded or dropped. A client that sends a
    /// mutation again while the first request still runs (say, after a
    /// timeout) thus gets the outcome of the first.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn claim(
        &self,
        user: UserId,
        id: MutationId,
    ) -> Result<Box<dyn MutationClaim>, RepositoryError>;
}

/// A mutation one request handles. Dropping it ends the claim without
/// recording anything.
#[async_trait]
pub trait MutationClaim: Send {
    /// Whether the mutation was applied before.
    fn was_applied(&self) -> bool;

    /// Records that the mutation was applied and ends the claim.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn record(self: Box<Self>) -> Result<(), RepositoryError>;
}
