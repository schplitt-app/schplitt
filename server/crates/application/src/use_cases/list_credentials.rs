//! Use case: how users can sign in at the identity provider, and what
//! deletes their passkeys and authenticator apps there (ADR 0002).

use std::sync::Arc;

use domain::UserId;
use uuid::Uuid;

use crate::ports::{
    AccountRepository, AuthorizationParameters, CredentialDirectory, Credentials,
    ProviderAccountError, RepositoryError,
};

#[derive(Debug, thiserror::Error)]
pub enum ListCredentialsError {
    /// Schplitt cannot look into this user's account at the provider.
    #[error("the identity provider does not tell the user's credentials")]
    Unknown,
    #[error(transparent)]
    Provider(#[from] ProviderAccountError),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

pub struct ListCredentials {
    accounts: Arc<dyn AccountRepository>,
    /// `None` without access to the provider's accounts.
    directory: Option<Arc<dyn CredentialDirectory>>,
}

impl ListCredentials {
    #[must_use]
    pub fn new(
        accounts: Arc<dyn AccountRepository>,
        directory: Option<Arc<dyn CredentialDirectory>>,
    ) -> Self {
        Self {
            accounts,
            directory,
        }
    }

    /// How the user can sign in, passkeys and authenticator apps oldest
    /// first.
    ///
    /// # Errors
    ///
    /// See [`ListCredentialsError`].
    pub async fn execute(&self, user: UserId) -> Result<Credentials, ListCredentialsError> {
        let directory = self
            .directory
            .as_ref()
            .ok_or(ListCredentialsError::Unknown)?;
        let identity = self
            .accounts
            .identity(user)
            .await?
            .ok_or(ListCredentialsError::Unknown)?;
        let mut credentials = directory
            .credentials(&identity)
            .await?
            .ok_or(ListCredentialsError::Unknown)?;
        credentials.passkeys.sort_by_key(|c| c.created_at);
        credentials.totp_apps.sort_by_key(|c| c.created_at);
        Ok(credentials)
    }

    /// What makes the provider ask the user whether to delete `credential`;
    /// `None` if Schplitt does not know the provider's way.
    #[must_use]
    pub fn deletion(&self, credential: Uuid) -> Option<AuthorizationParameters> {
        self.directory
            .as_ref()
            .map(|directory| directory.deletion(credential))
    }
}
