//! Why a use case about AI agents (ADR 0012) did nothing.

use crate::ports::RepositoryError;

#[derive(Debug, thiserror::Error)]
pub enum AgentError {
    /// No such app or key of the user's.
    #[error("not found")]
    NotFound,
    /// The user has as many approved apps and live keys as the server
    /// allows (`MAX_AI_CLIENTS_PER_USER`).
    #[error("too many AI clients")]
    TooManyClients,
    /// A key lives 1 to 365 days.
    #[error("invalid key lifetime")]
    InvalidLifetime,
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}
