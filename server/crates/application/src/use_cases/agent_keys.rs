//! Use cases: keys users make for AI clients that cannot sign in with
//! OAuth, such as a model running on their own computer (ADR 0012).

use std::sync::Arc;

use chrono::TimeDelta;
use domain::{AgentKey, AgentKeyId, AgentKeyName, User, UserId};

use crate::ports::{AgentRepository, RepositoryError};
use crate::use_cases::AgentError;

/// Live keys one user may have.
pub const MAX_AGENT_KEYS: usize = 20;

/// The longest a key lives, in days.
pub const MAX_KEY_DAYS: u16 = 365;

pub struct CreateAgentKey {
    agents: Arc<dyn AgentRepository>,
}

impl CreateAgentKey {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// The key and its token, shown once.
    ///
    /// # Errors
    ///
    /// [`AgentError::InvalidLifetime`] unless `days` is 1 to 365,
    /// [`AgentError::TooManyKeys`], [`AgentError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        name: &AgentKeyName,
        days: u16,
    ) -> Result<(AgentKey, String), AgentError> {
        if !(1..=MAX_KEY_DAYS).contains(&days) {
            return Err(AgentError::InvalidLifetime);
        }
        if self.agents.keys(user).await?.len() >= MAX_AGENT_KEYS {
            return Err(AgentError::TooManyKeys);
        }
        Ok(self
            .agents
            .create_key(user, name, TimeDelta::days(i64::from(days)))
            .await?)
    }
}

pub struct ListAgentKeys {
    agents: Arc<dyn AgentRepository>,
}

impl ListAgentKeys {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`RepositoryError`] if they cannot be read.
    pub async fn execute(&self, user: UserId) -> Result<Vec<AgentKey>, RepositoryError> {
        self.agents.keys(user).await
    }
}

pub struct RevokeAgentKey {
    agents: Arc<dyn AgentRepository>,
}

impl RevokeAgentKey {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`AgentError::NotFound`], [`AgentError::Storage`].
    pub async fn execute(&self, user: UserId, id: AgentKeyId) -> Result<(), AgentError> {
        if self.agents.revoke_key(user, id).await? {
            Ok(())
        } else {
            Err(AgentError::NotFound)
        }
    }
}

/// Whose key a client sent: a live key's owner.
pub struct IdentifyAgentKey {
    agents: Arc<dyn AgentRepository>,
}

impl IdentifyAgentKey {
    #[must_use]
    pub fn new(agents: Arc<dyn AgentRepository>) -> Self {
        Self { agents }
    }

    /// # Errors
    ///
    /// [`RepositoryError`] if the keys cannot be read.
    pub async fn execute(&self, token: &str) -> Result<Option<User>, RepositoryError> {
        Ok(self.agents.key_owner(token).await?.map(|(user, _)| user))
    }
}

#[cfg(test)]
mod tests;
