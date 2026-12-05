//! Port: storing users, keyed by the identity provider's issuer and
//! subject (ADR 0002).

use async_trait::async_trait;
use domain::User;

/// Profile data for creating or refreshing a user.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewUser {
    pub issuer: String,
    pub subject: String,
    /// Only used when the user is created.
    pub display_name: String,
    pub email: Option<String>,
    /// Only used when the user is created.
    pub locale: String,
    /// Whether the account needs no approval (ADR 0004); only used when
    /// the user is created.
    pub approved: bool,
}

/// The user, and whether this call created them.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpsertedUser {
    pub user: User,
    pub created: bool,
}

#[derive(Debug, thiserror::Error)]
#[error("user storage failed")]
pub struct RepositoryError(#[source] pub Box<dyn std::error::Error + Send + Sync>);

#[async_trait]
pub trait UserRepository: Send + Sync {
    /// Returns the user with this issuer and subject, creating it on first
    /// sight. Refreshes the e-mail; keeps name, locale and default
    /// currency, which the user owns (ADR 0004), and whether the account
    /// is approved. `None` if an admin declined this identity: it gets no
    /// user any more (ADR 0004).
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn upsert_by_identity(
        &self,
        user: &NewUser,
    ) -> Result<Option<UpsertedUser>, RepositoryError>;
}
