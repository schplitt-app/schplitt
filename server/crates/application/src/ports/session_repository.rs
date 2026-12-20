//! Port: web sessions (ADR 0002). The browser holds a random token; storage
//! keeps only its hash.

use std::fmt;
use std::time::Duration;

use async_trait::async_trait;
use domain::{User, UserId};

use crate::ports::RepositoryError;

/// The secret in the session cookie. `Debug` hides it, so it cannot end up
/// in logs by accident.
#[derive(Clone, PartialEq, Eq)]
pub struct SessionToken(String);

impl SessionToken {
    #[must_use]
    pub fn new(token: String) -> Self {
        Self(token)
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

impl fmt::Debug for SessionToken {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("SessionToken(..)")
    }
}

/// How long web sessions last.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SessionLifetime {
    /// A session not used for this long has ended.
    pub idle_timeout: Duration,
    /// A session ends this long after sign-in, used or not.
    pub max_age: Duration,
    /// Use is recorded at most this often, so ordinary requests only read.
    pub activity_interval: Duration,
}

impl Default for SessionLifetime {
    /// One week idle, at most 30 days in total.
    fn default() -> Self {
        Self {
            idle_timeout: Duration::from_hours(7 * 24),
            max_age: Duration::from_hours(30 * 24),
            activity_interval: Duration::from_mins(5),
        }
    }
}

#[async_trait]
pub trait SessionRepository: Send + Sync {
    /// Starts a session for the user and returns its new random token.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn create(&self, user: UserId, id_token: &str) -> Result<SessionToken, RepositoryError>;

    /// The user of a session that has not ended; records the use.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find_user(&self, token: &str) -> Result<Option<User>, RepositoryError>;

    /// Whether the session's user is `subject` at `issuer`; `None` if the
    /// session has ended.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn is_of_identity(
        &self,
        token: &str,
        issuer: &str,
        subject: &str,
    ) -> Result<Option<bool>, RepositoryError>;

    /// Ends a session and returns its ID token; `None` if there was none.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn delete(&self, token: &str) -> Result<Option<String>, RepositoryError>;

    /// Ends the web sessions of users at `issuer` whose ID token names the
    /// provider's session `session_id`, only of the user `subject` if one is
    /// given; without a session, all of that user's sessions. Returns how
    /// many ended; nothing ends if neither is given.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn delete_for_provider_session(
        &self,
        issuer: &str,
        subject: Option<&str>,
        session_id: Option<&str>,
    ) -> Result<u64, RepositoryError>;
}
