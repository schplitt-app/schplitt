//! Port: the accounts at other login providers, such as Google, that a
//! user's account at the identity provider is linked to (ADR 0002). Only
//! providers with an admin API tell; Keycloak is one.

use async_trait::async_trait;

use crate::ports::{AuthorizationParameters, ProviderAccountError, ProviderIdentity};

/// A login provider people can sign in with besides the identity
/// provider's own password and passkeys.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LoginProvider {
    /// Its name in requests, such as `google`; letters, digits and `-._`.
    pub alias: String,
    /// Its name for people, such as `Google`.
    pub name: String,
}

/// The user's account at a [`LoginProvider`].
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AccountLink {
    pub provider: String,
    /// What the account is called there, often an e-mail address.
    pub account: Option<String>,
}

/// Whether `alias` can name a login provider: only characters that need
/// no escaping in URLs and cookies.
#[must_use]
pub fn is_login_provider_alias(alias: &str) -> bool {
    !alias.is_empty()
        && alias.len() <= 64
        && alias
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b"-._".contains(&b))
}

#[async_trait]
pub trait LinkedAccountDirectory: Send + Sync {
    /// The login providers people can sign in with now.
    ///
    /// # Errors
    ///
    /// [`ProviderAccountError`] if the identity provider cannot be reached
    /// or refuses.
    async fn login_providers(&self) -> Result<Vec<LoginProvider>, ProviderAccountError>;

    /// The user's links, also to providers that are turned off; `None` if
    /// another identity provider holds the account.
    ///
    /// # Errors
    ///
    /// [`ProviderAccountError`] as above.
    async fn links(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Option<Vec<AccountLink>>, ProviderAccountError>;

    /// Removes the link; succeeds if it is gone already.
    ///
    /// # Errors
    ///
    /// [`ProviderAccountError`] as above.
    async fn unlink(
        &self,
        identity: &ProviderIdentity,
        provider: &str,
    ) -> Result<(), ProviderAccountError>;

    /// What makes the identity provider link an account at the login
    /// provider, once the user is signed in there and agrees.
    fn linking(&self, provider: &str) -> AuthorizationParameters;
}
