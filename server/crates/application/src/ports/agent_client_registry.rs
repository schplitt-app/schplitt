//! Port: the AI apps that registered themselves at the identity provider
//! (dynamic client registration, ADR 0012), which anyone may do without
//! signing in. Schplitt deletes those nobody connected, so they do not
//! fill the provider's limit.

use async_trait::async_trait;

#[derive(Debug, thiserror::Error)]
#[error("cannot manage AI app clients at the identity provider: {0}")]
pub struct AgentClientRegistryError(pub String);

/// A client an AI app registered itself.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegisteredAgentClient {
    /// The provider's own ID for it, used to look at and delete it.
    pub id: String,
    /// What the app signs in with; `agent_apps.client_id` for apps users
    /// connected.
    pub client_id: String,
}

#[async_trait]
pub trait AgentClientRegistry: Send + Sync {
    /// The clients AI apps registered themselves; never the provider's
    /// own, Schplitt's or those registered with a client ID metadata
    /// document.
    async fn self_registered(&self)
    -> Result<Vec<RegisteredAgentClient>, AgentClientRegistryError>;

    /// Whether someone holds a session with the client right now.
    async fn signed_in(
        &self,
        client: &RegisteredAgentClient,
    ) -> Result<bool, AgentClientRegistryError>;

    /// Deletes the client; succeeds if it is gone already.
    async fn delete(&self, client: &RegisteredAgentClient) -> Result<(), AgentClientRegistryError>;
}
