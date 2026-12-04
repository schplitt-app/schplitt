//! Use case: sign out of the web app and, through the browser, at the
//! identity provider.

use std::sync::Arc;

use crate::ports::{IdentityProvider, LoginError, SessionRepository};

pub struct Logout {
    provider: Arc<dyn IdentityProvider>,
    sessions: Arc<dyn SessionRepository>,
}

impl Logout {
    #[must_use]
    pub fn new(provider: Arc<dyn IdentityProvider>, sessions: Arc<dyn SessionRepository>) -> Self {
        Self { provider, sessions }
    }

    /// Ends the session and returns where to send the browser to sign out
    /// at the provider too; `None` if there is nothing to do there.
    ///
    /// # Errors
    ///
    /// [`LoginError::Storage`] if the session cannot be deleted; it may
    /// still be valid then. [`LoginError::ProviderUnavailable`] if the
    /// provider cannot be reached; the session has ended all the same.
    pub async fn execute(&self, token: &str) -> Result<Option<String>, LoginError> {
        match self.sessions.delete(token).await? {
            Some(id_token) => self.provider.logout_url(&id_token).await,
            None => Ok(None),
        }
    }
}
