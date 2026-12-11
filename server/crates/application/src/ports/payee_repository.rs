//! Port: where users want to be paid back (ADR 0011).

use async_trait::async_trait;
use domain::{PayeeDetails, UserId};

use crate::ports::RepositoryError;

#[async_trait]
pub trait PayeeRepository: Send + Sync {
    /// What `user` saved; empty if nothing.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, user: UserId) -> Result<PayeeDetails, RepositoryError>;

    /// Replaces what `user` saved; empty `details` delete it.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails or the user is gone.
    async fn save(&self, user: UserId, details: &PayeeDetails) -> Result<(), RepositoryError>;
}
