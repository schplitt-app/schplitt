//! Port: accounts waiting for an admin's approval (ADR 0004).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use domain::{User, UserId};

use crate::ports::RepositoryError;

/// An account waiting for approval.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PendingAccount {
    pub user: User,
    /// When the user first signed in to Schplitt.
    pub registered_at: DateTime<Utc>,
}

#[async_trait]
pub trait PendingAccountRepository: Send + Sync {
    /// The accounts waiting for approval, oldest first.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(&self) -> Result<Vec<PendingAccount>, RepositoryError>;

    /// The user, if their account waits for approval.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, user: UserId) -> Result<Option<User>, RepositoryError>;

    /// Approves the account; `None` if it does not wait (any more).
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn approve(&self, user: UserId) -> Result<Option<User>, RepositoryError>;
}
