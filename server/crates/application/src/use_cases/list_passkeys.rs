//! Use case: the passkeys users have at the identity provider, and what
//! deletes them there (ADR 0002).

use std::sync::Arc;

use domain::UserId;
use uuid::Uuid;

use crate::ports::{
    AccountRepository, AuthorizationParameters, Passkey, PasskeyDirectory, ProviderAccountError,
    RepositoryError,
};

#[derive(Debug, thiserror::Error)]
pub enum ListPasskeysError {
    /// Schplitt cannot look into this user's account at the provider.
    #[error("the identity provider does not tell the user's passkeys")]
    Unknown,
    #[error(transparent)]
    Provider(#[from] ProviderAccountError),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

pub struct ListPasskeys {
    accounts: Arc<dyn AccountRepository>,
    /// `None` without access to the provider's accounts.
    directory: Option<Arc<dyn PasskeyDirectory>>,
}

impl ListPasskeys {
    #[must_use]
    pub fn new(
        accounts: Arc<dyn AccountRepository>,
        directory: Option<Arc<dyn PasskeyDirectory>>,
    ) -> Self {
        Self {
            accounts,
            directory,
        }
    }

    /// The user's own passkeys, oldest first, each with what deletes it.
    ///
    /// # Errors
    ///
    /// See [`ListPasskeysError`].
    pub async fn execute(
        &self,
        user: UserId,
    ) -> Result<Vec<(Passkey, AuthorizationParameters)>, ListPasskeysError> {
        let directory = self.directory.as_ref().ok_or(ListPasskeysError::Unknown)?;
        let identity = self
            .accounts
            .identity(user)
            .await?
            .ok_or(ListPasskeysError::Unknown)?;
        let mut passkeys = directory
            .passkeys(&identity)
            .await?
            .ok_or(ListPasskeysError::Unknown)?;
        passkeys.sort_by_key(|passkey| passkey.created_at);
        Ok(passkeys
            .into_iter()
            .map(|passkey| {
                let deletion = directory.deletion(passkey.id);
                (passkey, deletion)
            })
            .collect())
    }

    /// What makes the provider ask the user whether to delete `passkey`;
    /// `None` if Schplitt does not know the provider's way.
    #[must_use]
    pub fn deletion(&self, passkey: Uuid) -> Option<AuthorizationParameters> {
        self.directory
            .as_ref()
            .map(|directory| directory.deletion(passkey))
    }
}
