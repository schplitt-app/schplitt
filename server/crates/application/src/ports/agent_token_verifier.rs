//! Port: verifying the access tokens AI apps send to the MCP endpoint
//! (ADR 0012).

use async_trait::async_trait;

use crate::ports::{AuthError, VerifiedIdentity};

/// A user for whom an AI app signed in.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AgentIdentity {
    pub user: VerifiedIdentity,
    /// The app's client at the provider (`azp` or `client_id`).
    pub client_id: String,
}

#[async_trait]
pub trait AgentTokenVerifier: Send + Sync {
    /// # Errors
    ///
    /// As [`crate::ports::TokenVerifier::verify`].
    async fn verify(&self, token: &str) -> Result<AgentIdentity, AuthError>;
}
