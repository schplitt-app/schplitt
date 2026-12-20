//! Use cases: the accounts at other login providers, such as Google, a
//! user can sign in with: list them and unlink one (ADR 0002). Linking goes
//! through the identity provider itself.

use std::sync::Arc;
use std::time::{Duration, SystemTime};

use domain::UserId;

use crate::ports::{
    AccountRepository, AuthorizationParameters, CredentialDirectory, LinkedAccountDirectory,
    ProviderAccountError, ProviderIdentity, RepositoryError, is_login_provider_alias,
};

/// How long ago the user may have signed in at the identity provider to
/// unlink an account, as Keycloak asks for its own changes.
pub const FRESH_SIGN_IN: Duration = Duration::from_mins(5);
/// Tolerated clock difference, and time for the request itself.
const LEEWAY: Duration = Duration::from_secs(30);

/// A login provider and the user's account there, if one is linked.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LinkedAccount {
    pub provider: String,
    /// The provider's name for people.
    pub name: String,
    pub linked: bool,
    /// What the linked account is called, if the provider says.
    pub account: Option<String>,
    /// Whether it is linked and another way to sign in would be left
    /// without it.
    pub can_unlink: bool,
}

#[derive(Debug, thiserror::Error)]
pub enum LinkedAccountError {
    /// Schplitt cannot look into this user's account at the provider.
    #[error("the identity provider does not tell the user's linked accounts")]
    Unknown,
    #[error("no account of this login provider is linked")]
    NotLinked,
    /// Without it, the user could not sign in any more.
    #[error("this is the user's only way to sign in")]
    LastSignInMethod,
    /// The user has to prove who they are: a stolen session alone must not
    /// change how they sign in.
    #[error("the user did not just sign in")]
    StaleSignIn,
    #[error(transparent)]
    Provider(#[from] ProviderAccountError),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

pub struct LinkedAccounts {
    accounts: Arc<dyn AccountRepository>,
    /// `None` without access to the provider's accounts.
    directories: Option<Directories>,
}

#[derive(Clone)]
pub struct Directories {
    pub links: Arc<dyn LinkedAccountDirectory>,
    pub credentials: Arc<dyn CredentialDirectory>,
}

impl LinkedAccounts {
    #[must_use]
    pub fn new(accounts: Arc<dyn AccountRepository>, directories: Option<Directories>) -> Self {
        Self {
            accounts,
            directories,
        }
    }

    /// Every login provider that is turned on, with the user's account.
    ///
    /// # Errors
    ///
    /// [`LinkedAccountError::Unknown`], [`LinkedAccountError::Provider`]
    /// and [`LinkedAccountError::Storage`].
    pub async fn list(&self, user: UserId) -> Result<Vec<LinkedAccount>, LinkedAccountError> {
        let (directories, identity) = self.account(user).await?;
        directories.accounts(&identity).await
    }

    /// What makes the identity provider link an account of `provider`;
    /// `None` without access to its accounts, or if it cannot be the name
    /// of one.
    #[must_use]
    pub fn linking(&self, provider: &str) -> Option<AuthorizationParameters> {
        self.directories
            .as_ref()
            .filter(|_| is_login_provider_alias(provider))
            .map(|directories| directories.links.linking(provider))
    }

    /// Unlinks the user's account of `provider`. `authenticated_at` is when
    /// the user last proved who they are at the identity provider.
    ///
    /// Two requests at the same moment could each take the other's account
    /// for the one left; the user then resets the password by mail.
    ///
    /// # Errors
    ///
    /// See [`LinkedAccountError`].
    pub async fn unlink(
        &self,
        user: UserId,
        provider: &str,
        authenticated_at: Option<SystemTime>,
    ) -> Result<(), LinkedAccountError> {
        if !is_fresh(authenticated_at, SystemTime::now()) {
            return Err(LinkedAccountError::StaleSignIn);
        }
        let (directories, identity) = self.account(user).await?;
        let account = directories
            .accounts(&identity)
            .await?
            .into_iter()
            .find(|account| account.provider == provider && account.linked)
            .ok_or(LinkedAccountError::NotLinked)?;
        if !account.can_unlink {
            return Err(LinkedAccountError::LastSignInMethod);
        }
        directories.links.unlink(&identity, provider).await?;
        Ok(())
    }

    async fn account(
        &self,
        user: UserId,
    ) -> Result<(&Directories, ProviderIdentity), LinkedAccountError> {
        let directories = self
            .directories
            .as_ref()
            .ok_or(LinkedAccountError::Unknown)?;
        let identity = self
            .accounts
            .identity(user)
            .await?
            .ok_or(LinkedAccountError::Unknown)?;
        Ok((directories, identity))
    }
}

impl Directories {
    async fn accounts(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Vec<LinkedAccount>, LinkedAccountError> {
        let links = self
            .links
            .links(identity)
            .await?
            .ok_or(LinkedAccountError::Unknown)?;
        let credentials = self
            .credentials
            .credentials(identity)
            .await?
            .ok_or(LinkedAccountError::Unknown)?;
        let providers = self.links.login_providers().await?;
        // Only what works now counts: a link to a provider that is turned
        // off lets nobody in, nor does an authenticator app alone.
        let linked = providers
            .iter()
            .filter(|provider| links.iter().any(|link| link.provider == provider.alias))
            .count();
        let can_unlink = credentials.has_password || !credentials.passkeys.is_empty() || linked > 1;
        Ok(providers
            .into_iter()
            .map(|provider| {
                let link = links.iter().find(|link| link.provider == provider.alias);
                LinkedAccount {
                    linked: link.is_some(),
                    account: link.and_then(|link| link.account.clone()),
                    can_unlink: link.is_some() && can_unlink,
                    provider: provider.alias,
                    name: provider.name,
                }
            })
            .collect())
    }
}

fn is_fresh(authenticated_at: Option<SystemTime>, now: SystemTime) -> bool {
    authenticated_at.is_some_and(|at| match now.duration_since(at) {
        Ok(ago) => ago <= FRESH_SIGN_IN + LEEWAY,
        // The provider's clock runs ahead.
        Err(ahead) => ahead.duration() <= LEEWAY,
    })
}

#[cfg(test)]
mod tests;
