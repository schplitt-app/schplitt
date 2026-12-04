//! Port: deleting a user's account at the identity provider (ADR 0004).
//! Only providers with an admin API can do this; Keycloak is one.

use async_trait::async_trait;

use crate::ports::ProviderIdentity;

#[derive(Debug, thiserror::Error)]
#[error("cannot delete the account at the identity provider: {0}")]
pub struct ProviderAccountError(pub String);

#[async_trait]
pub trait ProviderAccounts: Send + Sync {
    /// Whether this provider holds the account, i.e. the issuer is its
    /// own.
    fn manages(&self, identity: &ProviderIdentity) -> bool;

    /// Deletes the account; succeeds if it is gone already.
    ///
    /// # Errors
    ///
    /// [`ProviderAccountError`] if the provider cannot be reached or
    /// refuses.
    async fn delete(&self, identity: &ProviderIdentity) -> Result<(), ProviderAccountError>;
}
