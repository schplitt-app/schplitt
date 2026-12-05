//! Errors of the use cases that review accounts waiting for approval.

use crate::ports::RepositoryError;

#[derive(Debug, thiserror::Error)]
pub enum AccountReviewError {
    /// Only admins review accounts.
    #[error("only admins review accounts")]
    Forbidden,
    /// There is no such user, or their account does not wait for approval.
    #[error("the account does not wait for approval")]
    NotWaiting,
    /// The user is in groups after all (approval was off for a while), so
    /// declining would have to change them; nothing was deleted.
    #[error("the account is in groups")]
    InGroups,
    /// The identity provider did not delete the account; nothing was
    /// deleted.
    #[error("the identity provider did not delete the account")]
    ProviderUnavailable(String),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}
