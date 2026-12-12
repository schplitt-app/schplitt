//! Port: what the identity provider knows about an AI app's client
//! (ADR 0012), so users see where its tokens go before they let it in.

use async_trait::async_trait;
use domain::AgentClientInfo;

#[async_trait]
pub trait AgentClientDirectory: Send + Sync {
    /// The client's name and the host its tokens are sent to; `None` if
    /// the provider does not tell (or cannot be asked).
    async fn describe(&self, client_id: &str) -> Option<AgentClientInfo>;
}

/// For providers that cannot be asked: users see what the client ID
/// tells (see [`AgentClientInfo::from_client_id`]).
pub struct UnknownAgentClients;

#[async_trait]
impl AgentClientDirectory for UnknownAgentClients {
    async fn describe(&self, _client_id: &str) -> Option<AgentClientInfo> {
        None
    }
}
