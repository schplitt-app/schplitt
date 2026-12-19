//! Port: the passkeys a user has at the identity provider (ADR 0002). Only
//! providers with an admin API tell; Keycloak is one.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use uuid::Uuid;

use crate::ports::{AuthorizationParameters, ProviderAccountError, ProviderIdentity};

/// A passkey as the provider describes it; never its key.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Passkey {
    pub id: Uuid,
    /// The name the user gave it, if any.
    pub name: Option<String>,
    pub created_at: Option<DateTime<Utc>>,
}

#[async_trait]
pub trait PasskeyDirectory: Send + Sync {
    /// The user's passkeys; `None` if another provider holds the account.
    ///
    /// # Errors
    ///
    /// [`ProviderAccountError`] if the provider cannot be reached or
    /// refuses.
    async fn passkeys(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Option<Vec<Passkey>>, ProviderAccountError>;

    /// What makes the provider ask the user, once signed in there, whether
    /// to delete this passkey. The provider refuses if it is not theirs.
    fn deletion(&self, passkey: Uuid) -> AuthorizationParameters;
}
