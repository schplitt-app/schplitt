//! `TokenVerifier` adapter for AI agents (ADR 0012): checks the access
//! tokens that AI apps send to the MCP endpoint.
//!
//! Unlike the mobile app's tokens, these come from clients Schplitt does
//! not know in advance (the provider registers them on the fly), so any
//! client counts here; the user approves it in Schplitt before it reaches
//! anything. The token must be meant for the MCP endpoint alone (`aud`)
//! and carry the agent scope; the REST API refuses such tokens, and this
//! verifier refuses the app's.

use application::ports::{AgentIdentity, AgentTokenVerifier as AgentTokenVerifierPort, AuthError};
use async_trait::async_trait;
use jsonwebtoken::Validation;
use serde::Deserialize;

use super::OidcSetupError;
use super::signing_key_cache::SigningKeyCache;
use super::token_claims::{IdentityClaims, decode_verified, validation};

/// The scope an AI app asks for to use Schplitt for its user.
pub const AGENT_SCOPE: &str = "schplitt:agent";

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AgentTokenConfig {
    /// Must equal the tokens' `iss` exactly.
    pub issuer: String,
    /// The MCP endpoint's URL, expected in `aud`: `PUBLIC_URL/mcp`.
    pub resource: String,
}

pub struct AgentTokenVerifier {
    validation: Validation,
    keys: SigningKeyCache,
}

#[derive(Deserialize)]
struct AgentClaims {
    /// Space-separated (RFC 9068).
    scope: Option<String>,
    azp: Option<String>,
    /// RFC 9068 access tokens name the client here instead of `azp`.
    client_id: Option<String>,
    #[serde(flatten)]
    identity: IdentityClaims,
}

impl AgentTokenVerifier {
    /// # Errors
    ///
    /// As [`super::JwksTokenVerifier::new`].
    pub fn new(config: AgentTokenConfig) -> Result<Self, OidcSetupError> {
        super::check_issuer(&config.issuer)?;
        Ok(Self {
            validation: validation(&config.issuer, &config.resource),
            keys: SigningKeyCache::new(config.issuer)?,
        })
    }
}

#[async_trait]
impl AgentTokenVerifierPort for AgentTokenVerifier {
    async fn verify(&self, token: &str) -> Result<AgentIdentity, AuthError> {
        let claims: AgentClaims = decode_verified(token, &self.keys, &self.validation).await?;
        let scoped = claims
            .scope
            .as_deref()
            .is_some_and(|scope| scope.split(' ').any(|item| item == AGENT_SCOPE));
        if !scoped {
            return Err(AuthError::InvalidToken(format!("no {AGENT_SCOPE} scope")));
        }
        // Users approve apps by their client (ADR 0012).
        let client_id = claims
            .azp
            .or(claims.client_id)
            .filter(|client| !client.is_empty())
            .ok_or_else(|| AuthError::InvalidToken("no client".to_owned()))?;
        Ok(AgentIdentity {
            user: claims.identity.into_identity()?,
            client_id,
        })
    }
}

#[cfg(test)]
mod tests;
