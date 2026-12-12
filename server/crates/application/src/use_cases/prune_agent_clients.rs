//! Use case: delete the clients AI apps registered themselves at the
//! identity provider that nobody connected in Schplitt (ADR 0012). Anyone
//! may register one without signing in; left alone, such clients fill the
//! provider's limit and nobody could register any more. A daily job runs
//! it.

use std::sync::Arc;
use std::time::Duration;

use chrono::TimeDelta;

use crate::ports::{
    AgentClientRegistry, AgentClientRegistryError, AgentRepository, RepositoryError,
};

#[derive(Debug, thiserror::Error)]
pub enum PruneAgentClientsError {
    #[error(transparent)]
    Provider(#[from] AgentClientRegistryError),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

pub struct PruneAgentClients {
    agents: Arc<dyn AgentRepository>,
    registry: Arc<dyn AgentClientRegistry>,
    grace: TimeDelta,
}

impl PruneAgentClients {
    /// Deletes a client once it has gone `grace` without any user
    /// connecting it.
    #[must_use]
    pub fn new(
        agents: Arc<dyn AgentRepository>,
        registry: Arc<dyn AgentClientRegistry>,
        grace: Duration,
    ) -> Self {
        Self {
            agents,
            registry,
            grace: TimeDelta::from_std(grace).unwrap_or(TimeDelta::MAX),
        }
    }

    /// Deletes the clients no user connected for `grace`, unless someone
    /// is signed in with one right now (an app that has not called
    /// Schplitt yet); returns how many. A client the provider refuses to
    /// delete is logged and tried again next time. Like the permissions,
    /// it looks before it deletes: a user connecting an app in the same
    /// moment may lose its client, and the app registers again.
    ///
    /// # Errors
    ///
    /// [`PruneAgentClientsError`] if the provider cannot list its clients
    /// or the database fails; clients deleted before stay deleted.
    pub async fn execute(&self) -> Result<usize, PruneAgentClientsError> {
        let clients = self.registry.self_registered().await?;
        let ids: Vec<String> = clients
            .iter()
            .map(|client| client.client_id.clone())
            .collect();
        let due = self.agents.unused_clients(&ids, self.grace).await?;
        let mut deleted = 0;
        for client in clients
            .iter()
            .filter(|client| due.contains(&client.client_id))
        {
            let result = match self.registry.signed_in(client).await {
                Ok(true) => continue,
                Ok(false) => self.registry.delete(client).await,
                Err(error) => Err(error),
            };
            match result {
                Ok(()) => deleted += 1,
                Err(error) => tracing::warn!(%error, "cannot delete an unused AI app client"),
            }
        }
        Ok(deleted)
    }
}

#[cfg(test)]
mod tests;
