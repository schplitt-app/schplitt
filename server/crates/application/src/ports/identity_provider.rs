//! Port: signing in to the web app at the identity provider, with the OIDC
//! authorization code flow and PKCE (ADR 0002). The server is the
//! client; the browser never sees a token.

use std::fmt;

use async_trait::async_trait;

use crate::ports::{RepositoryError, VerifiedIdentity};

/// Where to send the browser to sign in, and what the callback must match.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AuthorizationRequest {
    pub url: String,
    pub pending: PendingLogin,
}

/// Parameters the provider needs in the authorization request on top of
/// the OIDC ones to let the user change something about their account,
/// such as Keycloak's `kc_action=webauthn-register-passwordless` to add a
/// passkey (see [`AccountActions`], ADR 0002).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AuthorizationParameters(Vec<(String, String)>);

/// One of the `OIDC_*_PARAMS` is not `name=value` pairs joined by `&`, or
/// names a parameter of OIDC itself.
#[derive(Debug, thiserror::Error)]
#[error(
    "expected name=value pairs joined by & (letters, digits and -._~: only), \
     without OIDC's own parameters such as state or prompt; got {0:?}"
)]
pub struct InvalidAuthorizationParameters(String);

impl AuthorizationParameters {
    /// Parameters the sign-in sets itself, as overriding them could send
    /// the code elsewhere or weaken the request, and those `AppAuth` takes
    /// only through fields of its own: it crashes the Android app if they
    /// come as additional parameters.
    const RESERVED: &[&str] = &[
        "response_type",
        "response_mode",
        "client_id",
        "redirect_uri",
        "scope",
        "state",
        "nonce",
        "code_challenge",
        "code_challenge_method",
        "resource",
        "request",
        "request_uri",
        "prompt",
        "login_hint",
        "display",
        "ui_locales",
        "claims",
        "claims_locales",
    ];

    /// Reads `name=value&name=value`. Names and values take only
    /// characters that need no escaping in a URL, so nothing is decoded.
    ///
    /// # Errors
    ///
    /// [`InvalidAuthorizationParameters`] for anything else, an empty
    /// list, or a reserved name.
    pub fn parse(value: &str) -> Result<Self, InvalidAuthorizationParameters> {
        let invalid = || InvalidAuthorizationParameters(value.to_owned());
        let plain = |part: &str| {
            !part.is_empty()
                && part
                    .bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b"-._~:".contains(&b))
        };
        let pairs = value
            .trim()
            .split('&')
            .map(|pair| {
                let (name, value) = pair.split_once('=').ok_or_else(invalid)?;
                if !plain(name) || !plain(value) || Self::RESERVED.contains(&name) {
                    return Err(invalid());
                }
                Ok((name.to_owned(), value.to_owned()))
            })
            .collect::<Result<Vec<_>, _>>()?;
        Ok(Self(pairs))
    }

    /// One parameter whose name and value Schplitt itself chose.
    #[must_use]
    pub fn new(name: &str, value: &str) -> Self {
        Self(vec![(name.to_owned(), value.to_owned())])
    }

    /// The pairs in the order given.
    #[must_use]
    pub fn pairs(&self) -> &[(String, String)] {
        &self.0
    }
}

/// What a user can change about their account at the provider.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AccountAction {
    AddPasskey,
    ChangePassword,
    ChangeEmail,
    AddTotp,
}

/// What makes the provider offer each [`AccountAction`]; `None` for those
/// this server has not set up, which clients then do not offer.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct AccountActions {
    /// `OIDC_ADD_PASSKEY_PARAMS`
    pub add_passkey: Option<AuthorizationParameters>,
    /// `OIDC_CHANGE_PASSWORD_PARAMS`
    pub change_password: Option<AuthorizationParameters>,
    /// `OIDC_CHANGE_EMAIL_PARAMS`
    pub change_email: Option<AuthorizationParameters>,
    /// `OIDC_ADD_TOTP_PARAMS`
    pub add_totp: Option<AuthorizationParameters>,
}

impl AccountActions {
    #[must_use]
    pub fn parameters(&self, action: AccountAction) -> Option<&AuthorizationParameters> {
        match action {
            AccountAction::AddPasskey => &self.add_passkey,
            AccountAction::ChangePassword => &self.change_password,
            AccountAction::ChangeEmail => &self.change_email,
            AccountAction::AddTotp => &self.add_totp,
        }
        .as_ref()
    }
}

/// The secrets of one sign-in attempt. The browser that started it keeps
/// them in a short-lived httpOnly cookie, which binds the callback to that
/// browser.
#[derive(Clone, PartialEq, Eq)]
pub struct PendingLogin {
    /// Echoed by the provider; must match on the callback.
    pub state: String,
    /// Must reappear in the ID token.
    pub nonce: String,
    /// PKCE: proves at the token endpoint that we started the attempt.
    pub code_verifier: String,
}

impl fmt::Debug for PendingLogin {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("PendingLogin { .. }")
    }
}

/// A completed sign-in at the provider.
#[derive(Clone, PartialEq, Eq)]
pub struct ProviderLogin {
    pub identity: VerifiedIdentity,
    /// Kept with the session and sent back when signing out at the provider.
    pub id_token: String,
}

impl fmt::Debug for ProviderLogin {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("ProviderLogin")
            .field("identity", &self.identity)
            .finish_non_exhaustive()
    }
}

/// The provider ended a user's session there and says so on the back
/// channel (OIDC Back-Channel Logout 1.0): the web sessions that began
/// with it end too.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProviderLogout {
    pub issuer: String,
    /// The user; some providers name only the session (Rauthy).
    pub subject: Option<String>,
    /// The provider's session (`sid`); `None` ends all of the user's web
    /// sessions. At least one of the two is there.
    pub session_id: Option<String>,
}

#[derive(Debug, thiserror::Error)]
pub enum LoginError {
    /// The attempt must not succeed: wrong state, a code that is invalid or
    /// used up, or an ID token that fails verification. The reason is for
    /// logs only.
    #[error("sign-in rejected: {0}")]
    Rejected(String),
    /// The identity provider cannot be reached right now.
    #[error("identity provider unavailable: {0}")]
    ProviderUnavailable(String),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

#[async_trait]
pub trait IdentityProvider: Send + Sync {
    /// Starts a sign-in attempt with fresh random secrets; `extra` goes
    /// into the request as well.
    ///
    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider's endpoints
    /// cannot be discovered.
    async fn authorization_request(
        &self,
        extra: Option<&AuthorizationParameters>,
    ) -> Result<AuthorizationRequest, LoginError>;

    /// Exchanges the code from the callback for an ID token and verifies it.
    ///
    /// # Errors
    ///
    /// [`LoginError::Rejected`] if the code or the ID token is not accepted,
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    async fn redeem(&self, code: &str, pending: &PendingLogin)
    -> Result<ProviderLogin, LoginError>;

    /// Where to send the browser to sign out at the provider as well; it
    /// returns to the web app afterwards. `None` if the provider offers no
    /// sign-out endpoint.
    ///
    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider's endpoints
    /// cannot be discovered.
    async fn logout_url(&self, id_token_hint: &str) -> Result<Option<String>, LoginError>;

    /// Verifies a logout token the provider sent on the back channel.
    ///
    /// # Errors
    ///
    /// [`LoginError::Rejected`] if the token is not a valid logout token
    /// for this client, [`LoginError::ProviderUnavailable`] if the signing
    /// keys cannot be fetched.
    async fn verify_logout_token(&self, token: &str) -> Result<ProviderLogout, LoginError>;
}

#[cfg(test)]
mod tests;
