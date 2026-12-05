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
    /// The user is the only owner of a group with other members (approval
    /// was off for a while), so the account cannot be deleted; it stays
    /// declined.
    #[error("the account is in groups")]
    InGroups,
    /// The identity provider did not delete the account; nothing was
    /// deleted.
    #[error("the identity provider did not delete the account")]
    ProviderUnavailable(String),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}
