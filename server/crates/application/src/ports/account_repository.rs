//! Port: deleting a user's account with everything that belongs only to
//! them (ADR 0004).

use std::future::Future;
use std::pin::Pin;

use async_trait::async_trait;
use domain::{GroupId, UserId};

use crate::ports::{ProviderAccountError, RepositoryError};

/// Who the user is at the identity provider (ADR 0002).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProviderIdentity {
    pub issuer: String,
    pub subject: String,
}

/// Runs inside the deletion, after every row is written and checked and
/// before the commit; if it fails, nothing is deleted.
pub type BeforeCommit<'a> =
    Pin<Box<dyn Future<Output = Result<(), ProviderAccountError>> + Send + 'a>>;

#[derive(Debug, thiserror::Error)]
pub enum AccountWriteError {
    /// A group changed since the use case looked: someone joined a group
    /// that was to be deleted, or the user is now its only owner.
    #[error("a group of the user changed meanwhile")]
    GroupChanged,
    #[error(transparent)]
    Provider(#[from] ProviderAccountError),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

#[async_trait]
pub trait AccountRepository: Send + Sync {
    /// The user's identity at the provider; `None` if there is no such
    /// user.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn identity(&self, user: UserId) -> Result<Option<ProviderIdentity>, RepositoryError>;

    /// In one transaction: marks the groups in `alone_in` as deleted, as
    /// long as no other member with an account is in them; revokes the
    /// user's invites; turns each of the user's memberships, current or
    /// past, into a placeholder with the user's name; and deletes the
    /// user with their sessions, devices and processed mutations. Then
    /// runs `before_commit` and commits only if it succeeds.
    ///
    /// # Errors
    ///
    /// [`AccountWriteError::GroupChanged`] if a group would be left
    /// without an owner, [`AccountWriteError::Provider`] if
    /// `before_commit` fails, [`AccountWriteError::Storage`].
    async fn delete(
        &self,
        user: UserId,
        alone_in: &[GroupId],
        before_commit: BeforeCommit<'_>,
    ) -> Result<(), AccountWriteError>;
}
