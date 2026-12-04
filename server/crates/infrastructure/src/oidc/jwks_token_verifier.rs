//! `TokenVerifier` adapter: checks the mobile apps' access tokens against the
//! signing keys the OIDC provider publishes, as an OAuth 2.0 resource server.

use application::ports::{AuthError, TokenVerifier, VerifiedIdentity};
use async_trait::async_trait;
use jsonwebtoken::Validation;

use super::OidcSetupError;
use super::signing_key_cache::SigningKeyCache;
use super::token_claims::{TokenClaims, decode_verified, validation};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OidcConfig {
    /// Must equal the tokens' `iss` exactly, e.g.
    /// `https://auth.example.com/realms/schplitt`.
    pub issuer: String,
    /// Expected in `aud`, e.g. `schplitt-api`.
    pub audience: String,
    /// Client ID of the mobile app, expected in `azp` or `client_id`.
    /// Tokens issued to any other client are rejected; the web app uses a
    /// session instead of bearer tokens.
    pub app_client_id: String,
}

pub struct JwksTokenVerifier {
    app_client_id: String,
    validation: Validation,
    /// Visible to the sibling test modules, which shorten its intervals.
    pub(super) keys: SigningKeyCache,
}

impl JwksTokenVerifier {
    /// Keys are fetched on first use, so the server starts even while the
    /// provider is down.
    ///
    /// # Errors
    ///
    /// [`OidcSetupError::InvalidIssuer`] unless the issuer is an absolute
    /// http(s) URL; [`OidcSetupError::Http`] if the client cannot be built.
    pub fn new(config: OidcConfig) -> Result<Self, OidcSetupError> {
        super::check_issuer(&config.issuer)?;
        Ok(Self {
            app_client_id: config.app_client_id,
            validation: validation(&config.issuer, &config.audience),
            keys: SigningKeyCache::new(config.issuer)?,
        })
    }
}

#[async_trait]
impl TokenVerifier for JwksTokenVerifier {
    async fn verify(&self, token: &str) -> Result<VerifiedIdentity, AuthError> {
        let claims: TokenClaims = decode_verified(token, &self.keys, &self.validation).await?;
        let client = claims.azp.as_deref().or(claims.client_id.as_deref());
        if client != Some(self.app_client_id.as_str()) {
            return Err(AuthError::InvalidToken(format!(
                "issued to client {}",
                client.unwrap_or("(none)")
            )));
        }
        claims.into_identity()
    }
}

#[cfg(test)]
mod tests;
