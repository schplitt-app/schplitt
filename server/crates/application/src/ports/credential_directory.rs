//! Port: how a user can sign in at the identity provider: password,
//! passkeys, authenticator apps (ADR 0002). Only providers with an admin
//! API tell; Keycloak is one.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use uuid::Uuid;

use crate::ports::{AuthorizationParameters, ProviderAccountError, ProviderIdentity};

/// A passkey or an authenticator app as the provider describes it; never
/// its key.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Credential {
    pub id: Uuid,
    /// The name the user gave it, if any.
    pub name: Option<String>,
    pub created_at: Option<DateTime<Utc>>,
}

/// Everything a user can sign in with at the provider itself.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Credentials {
    /// Accounts from another provider, such as Google, have none at first.
    pub has_password: bool,
    pub passkeys: Vec<Credential>,
    /// Authenticator apps with one-time codes, asked for after the password.
    pub totp_apps: Vec<Credential>,
}

#[async_trait]
pub trait CredentialDirectory: Send + Sync {
    /// The user's credentials; `None` if another provider holds the account.
    ///
    /// # Errors
    ///
    /// [`ProviderAccountError`] if the provider cannot be reached or
    /// refuses.
    async fn credentials(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Option<Credentials>, ProviderAccountError>;

    /// What makes the provider ask the user, once signed in there, whether
    /// to delete this passkey or authenticator app. The provider refuses
    /// if it is not theirs.
    fn deletion(&self, credential: Uuid) -> AuthorizationParameters;
}
