//! Port: verifying bearer access tokens (ADR 0002). Adapters check the
//! token; this module defines what a verified caller looks like.

use std::time::SystemTime;

use async_trait::async_trait;

/// A caller whose access token passed verification: signature, issuer,
/// audience, client and expiry.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VerifiedIdentity {
    pub issuer: String,
    pub subject: String,
    /// Only set when the provider has verified the address. Never use it to
    /// link accounts; users are identified by issuer and subject alone.
    pub email: Option<String>,
    pub name: Option<String>,
    pub preferred_username: Option<String>,
    pub locale: Option<String>,
    /// When the user last proved who they are at the provider
    /// (`auth_time`), if it says.
    pub authenticated_at: Option<SystemTime>,
}

#[derive(Debug, thiserror::Error)]
pub enum AuthError {
    /// The caller's fault: malformed, expired, or meant for someone else.
    /// The reason is for logs only and must not be shown to the caller.
    #[error("invalid access token: {0}")]
    InvalidToken(String),
    /// The identity provider cannot be reached to fetch its signing keys.
    #[error("identity provider unavailable: {0}")]
    ProviderUnavailable(String),
}

/// Verifies an OAuth 2.0 bearer access token.
#[async_trait]
pub trait TokenVerifier: Send + Sync {
    /// # Errors
    ///
    /// [`AuthError::InvalidToken`] if the token must be rejected,
    /// [`AuthError::ProviderUnavailable`] if it cannot be checked right now.
    async fn verify(&self, token: &str) -> Result<VerifiedIdentity, AuthError>;
}
