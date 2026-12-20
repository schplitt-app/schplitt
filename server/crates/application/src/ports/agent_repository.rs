//! Port: what Schplitt keeps about AI agents (ADR 0012): each user's
//! limit, the AI apps they let in or refused, and their agent keys.

use async_trait::async_trait;
use chrono::TimeDelta;
use domain::{
    AgentAccess, AgentApp, AgentAppId, AgentAppStatus, AgentClientInfo, AgentKey, AgentKeyId,
    AgentKeyName, User, UserId,
};

use crate::ports::RepositoryError;

#[async_trait]
pub trait AgentRepository: Send + Sync {
    /// The user's own limit for all their agents.
    async fn access(&self, user: UserId) -> Result<AgentAccess, RepositoryError>;

    async fn set_access(&self, user: UserId, access: AgentAccess) -> Result<(), RepositoryError>;

    /// The user's app with this client ID, if it ever signed in.
    async fn find_app(
        &self,
        user: UserId,
        client_id: &str,
    ) -> Result<Option<AgentApp>, RepositoryError>;

    /// The app, recorded as pending with `info` if it is new; an app that
    /// signs in twice at once is recorded once.
    async fn add_app(
        &self,
        user: UserId,
        client_id: &str,
        info: &AgentClientInfo,
    ) -> Result<AgentApp, RepositoryError>;

    /// Newest first.
    async fn apps(&self, user: UserId) -> Result<Vec<AgentApp>, RepositoryError>;

    /// `None` if the user has no such app.
    async fn set_status(
        &self,
        user: UserId,
        id: AgentAppId,
        status: AgentAppStatus,
    ) -> Result<Option<AgentApp>, RepositoryError>;

    /// Approves the app if it still waits for the user, so that a decision
    /// made meanwhile stands. `None` if it does not wait, or is gone.
    async fn approve_pending(
        &self,
        user: UserId,
        id: AgentAppId,
    ) -> Result<Option<AgentApp>, RepositoryError>;

    /// Forgets the app; it has to be approved again when it signs in
    /// again. `false` if the user has no such app.
    async fn remove_app(&self, user: UserId, id: AgentAppId) -> Result<bool, RepositoryError>;

    /// Notes that an approved app was just used.
    async fn app_used(&self, id: AgentAppId) -> Result<(), RepositoryError>;

    /// A new key and its token, which is not kept and cannot be shown
    /// again; it ends after `lifetime`.
    async fn create_key(
        &self,
        user: UserId,
        name: &AgentKeyName,
        lifetime: TimeDelta,
    ) -> Result<(AgentKey, String), RepositoryError>;

    /// The keys that still work, newest first.
    async fn keys(&self, user: UserId) -> Result<Vec<AgentKey>, RepositoryError>;

    /// `false` if the user has no such key that still works.
    async fn revoke_key(&self, user: UserId, id: AgentKeyId) -> Result<bool, RepositoryError>;

    /// Notes which of these self-registered clients no user connected
    /// (has no app row of any user) and forgets all other clients noted
    /// before; returns those first noted at least `grace` ago.
    async fn unused_clients(
        &self,
        client_ids: &[String],
        grace: TimeDelta,
    ) -> Result<Vec<String>, RepositoryError>;

    /// Whose live key the token is; notes that it was used.
    async fn key_owner(&self, token: &str) -> Result<Option<(User, AgentKeyId)>, RepositoryError>;
}
