//! Use cases: AI apps that signed in for a user, which reach the user's
//! data only once the user approved them (ADR 0012).

use std::sync::Arc;

use domain::{AgentApp, AgentAppId, AgentAppStatus, AgentClientInfo, UserId};

use crate::ports::{AgentClientDirectory, AgentRepository, RepositoryError};
use crate::use_cases::AgentError;

/// An app calls the MCP endpoint for the user: the app as the user decided
/// about it, recorded as pending the first time, with what the provider
/// tells about it.
pub struct AuthorizeAgentApp {
    agents: Arc<dyn AgentRepository>,
    directory: Arc<dyn AgentClientDirectory>,
}

impl AuthorizeAgentApp {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>, directory: Arc<dyn AgentClientDirectory>) -> Self {
        Self { agents, directory }
    }

    /// # Errors
    ///
    /// [`RepositoryError`] if the apps cannot be read or written.
    pub async fn execute(
        &self,
        user: UserId,
        client_id: &str,
    ) -> Result<AgentApp, RepositoryError> {
        if let Some(app) = self.agents.find_app(user, client_id).await? {
            if app.status == AgentAppStatus::Approved {
                self.agents.app_used(app.id).await?;
            }
            return Ok(app);
        }
        let info = match self.directory.describe(client_id).await {
            Some(info) => info,
            None => AgentClientInfo::from_client_id(client_id),
        };
        self.agents.add_app(user, client_id, &info).await
    }
}

pub struct ListAgentApps {
    agents: Arc<dyn AgentRepository>,
}

impl ListAgentApps {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`RepositoryError`] if they cannot be read.
    pub async fn execute(&self, user: UserId) -> Result<Vec<AgentApp>, RepositoryError> {
        self.agents.apps(user).await
    }
}

/// The user lets an app in, or refuses it; either can be changed later.
pub struct DecideAgentApp {
    agents: Arc<dyn AgentRepository>,
}

impl DecideAgentApp {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`AgentError::NotFound`] for apps that are not the user's,
    /// [`AgentError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        id: AgentAppId,
        approve: bool,
    ) -> Result<AgentApp, AgentError> {
        let status = if approve {
            AgentAppStatus::Approved
        } else {
            AgentAppStatus::Rejected
        };
        self.agents
            .set_status(user, id, status)
            .await?
            .ok_or(AgentError::NotFound)
    }
}

/// The user disconnects an app; signing in again asks them again.
pub struct RemoveAgentApp {
    agents: Arc<dyn AgentRepository>,
}

impl RemoveAgentApp {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`AgentError::NotFound`], [`AgentError::Storage`].
    pub async fn execute(&self, user: UserId, id: AgentAppId) -> Result<(), AgentError> {
        if self.agents.remove_app(user, id).await? {
            Ok(())
        } else {
            Err(AgentError::NotFound)
        }
    }
}

#[cfg(test)]
mod tests;
