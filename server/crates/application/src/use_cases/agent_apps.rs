//! Use cases: AI apps that signed in for a user, which reach the user's
//! data only once the user approved them (ADR 0012).

use std::sync::Arc;

use domain::{AgentApp, AgentAppId, AgentAppStatus, AgentClientInfo, TrustedAgentHosts, UserId};

use crate::ports::{AgentClientDirectory, AgentRepository, RepositoryError};
use crate::use_cases::AgentError;

/// An app calls the MCP endpoint for the user: the app as the user decided
/// about it, recorded the first time with what the provider tells about it.
/// It then waits for the user, unless it is a trusted host's own (see
/// [`TrustedAgentHosts`]): such an app is approved at once, or later once
/// the user's limit allows, since signing in and agreeing at the provider
/// was the user's decision.
pub struct AuthorizeAgentApp {
    agents: Arc<dyn AgentRepository>,
    directory: Arc<dyn AgentClientDirectory>,
    trusted: TrustedAgentHosts,
    max_clients: usize,
}

impl AuthorizeAgentApp {
    #[must_use]
    pub fn new(
        agents: Arc<dyn AgentRepository>,
        directory: Arc<dyn AgentClientDirectory>,
        trusted: TrustedAgentHosts,
        max_clients: usize,
    ) -> Self {
        Self {
            agents,
            directory,
            trusted,
            max_clients,
        }
    }

    /// # Errors
    ///
    /// [`RepositoryError`] if the apps cannot be read or written.
    pub async fn execute(
        &self,
        user: UserId,
        client_id: &str,
    ) -> Result<AgentApp, RepositoryError> {
        let (app, info) = match self.agents.find_app(user, client_id).await? {
            Some(app) if app.status == AgentAppStatus::Approved => {
                self.agents.app_used(app.id).await?;
                return Ok(app);
            }
            // Only the provider can tell whether a waiting app is trusted.
            Some(app)
                if app.status == AgentAppStatus::Rejected || !self.trusted.may_trust(client_id) =>
            {
                return Ok(app);
            }
            Some(app) => match self.directory.describe(client_id).await {
                Some(info) => (app, info),
                None => return Ok(app),
            },
            None => {
                let info = match self.directory.describe(client_id).await {
                    Some(info) => info,
                    None => AgentClientInfo::from_client_id(client_id),
                };
                (self.agents.add_app(user, client_id, &info).await?, info)
            }
        };
        // Another call may have added it first, and the user decided.
        if app.status != AgentAppStatus::Pending
            || !self.trusted.trusts(client_id, &info)
            || clients_in_use(self.agents.as_ref(), user).await? >= self.max_clients
        {
            return Ok(app);
        }
        let Some(approved) = self
            .agents
            .set_status(user, app.id, AgentAppStatus::Approved)
            .await?
        else {
            // Removed in the meantime: it is asked about again.
            return Ok(app);
        };
        self.agents.app_used(approved.id).await?;
        Ok(approved)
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

/// The AI clients a user has: approved apps and keys that still work.
/// Pending and refused apps reach nothing and do not count.
pub(crate) async fn clients_in_use(
    agents: &dyn AgentRepository,
    user: UserId,
) -> Result<usize, RepositoryError> {
    let apps = agents.apps(user).await?;
    Ok(approved(&apps) + agents.keys(user).await?.len())
}

fn approved(apps: &[AgentApp]) -> usize {
    apps.iter()
        .filter(|app| app.status == AgentAppStatus::Approved)
        .count()
}

/// The user lets an app in, or refuses it; either can be changed later.
/// Like the permissions, the limit is checked before the write: two
/// approvals at the same moment can pass it by one.
pub struct DecideAgentApp {
    agents: Arc<dyn AgentRepository>,
    max_clients: usize,
}

impl DecideAgentApp {
    /// A user may have `max_clients` approved apps and live keys together.
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>, max_clients: usize) -> Self {
        Self {
            agents,
            max_clients,
        }
    }

    /// # Errors
    ///
    /// [`AgentError::NotFound`] for apps that are not the user's,
    /// [`AgentError::TooManyClients`] to approve one more than allowed,
    /// [`AgentError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        id: AgentAppId,
        approve: bool,
    ) -> Result<AgentApp, AgentError> {
        let status = if approve {
            let apps = self.agents.apps(user).await?;
            let app = apps
                .iter()
                .find(|app| app.id == id)
                .ok_or(AgentError::NotFound)?;
            if app.status != AgentAppStatus::Approved
                && approved(&apps) + self.agents.keys(user).await?.len() >= self.max_clients
            {
                return Err(AgentError::TooManyClients);
            }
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
