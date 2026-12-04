//! Use case: find the user behind a web session cookie.

use std::sync::Arc;

use domain::User;

use crate::ports::{RepositoryError, SessionRepository};

pub struct AuthenticateSession {
    sessions: Arc<dyn SessionRepository>,
}

impl AuthenticateSession {
    #[must_use]
    pub fn new(sessions: Arc<dyn SessionRepository>) -> Self {
        Self { sessions }
    }

    /// `None` if the session is unknown or has ended.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn execute(&self, token: &str) -> Result<Option<User>, RepositoryError> {
        self.sessions.find_user(token).await
    }
}
