//! Use cases: the user's own limit for their AI agents (ADR 0012).

use std::sync::Arc;

use domain::{AgentAccess, UserId};

use crate::ports::{AgentRepository, RepositoryError};

pub struct GetAgentAccess {
    agents: Arc<dyn AgentRepository>,
}

impl GetAgentAccess {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`RepositoryError`] if it cannot be read.
    pub async fn execute(&self, user: UserId) -> Result<AgentAccess, RepositoryError> {
        self.agents.access(user).await
    }
}

pub struct SetAgentAccess {
    agents: Arc<dyn AgentRepository>,
}

impl SetAgentAccess {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// Every user decides for themselves.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if it cannot be saved.
    pub async fn execute(&self, user: UserId, access: AgentAccess) -> Result<(), RepositoryError> {
        self.agents.set_access(user, access).await
    }
}
