//! OIDC (ADR 0002): verifying the mobile apps' and AI agents' (ADR 0012)
//! access tokens against the identity provider's signing keys, signing in
//! to the web app with the authorization code flow, and the provider's
//! back-channel logout.

mod agent_token_verifier;
mod discovery;
mod http_client;
mod identity_provider;
mod jwks_token_verifier;
mod logout_token;
mod provider_check;
mod signing_key_cache;
mod token_claims;

#[cfg(test)]
mod fake_provider;

pub use agent_token_verifier::{AGENT_SCOPE, AgentTokenConfig, AgentTokenVerifier};
pub use identity_provider::{OidcIdentityProvider, WebClientConfig};
pub use jwks_token_verifier::{JwksTokenVerifier, OidcConfig};
pub use provider_check::{Finding, Verdict, check_provider};

#[derive(Debug, thiserror::Error)]
pub enum OidcSetupError {
    #[error("the issuer must be an absolute http(s) URL, got {0:?}")]
    InvalidIssuer(String),
    #[error("not an absolute URL: {0:?}")]
    InvalidUrl(String),
    #[error("cannot build the HTTP client")]
    Http(#[from] reqwest::Error),
}

/// Rejects issuers that are not absolute http(s) URLs at startup, instead
/// of failing on every request later.
fn check_issuer(issuer: &str) -> Result<(), OidcSetupError> {
    let invalid = || OidcSetupError::InvalidIssuer(issuer.to_owned());
    let url = url::Url::parse(issuer).map_err(|_| invalid())?;
    if matches!(url.scheme(), "http" | "https") && url.has_host() {
        Ok(())
    } else {
        Err(invalid())
    }
}
