//! Use case: the identity provider ended a user's session and says so on
//! the back channel (OIDC Back-Channel Logout 1.0, ADR 0002); the web
//! sessions that began with it end too.

use std::sync::Arc;

use crate::ports::{IdentityProvider, LoginError, SessionRepository};

pub struct EndProviderSession {
    provider: Arc<dyn IdentityProvider>,
    sessions: Arc<dyn SessionRepository>,
}

impl EndProviderSession {
    #[must_use]
    pub fn new(provider: Arc<dyn IdentityProvider>, sessions: Arc<dyn SessionRepository>) -> Self {
        Self { provider, sessions }
    }

    /// Verifies the provider's logout token and ends the matching web
    /// sessions; returns how many ended. Nothing to end is no error: the
    /// user may have signed out here first, or never used the web app.
    ///
    /// # Errors
    ///
    /// [`LoginError::Rejected`] if the token is not valid,
    /// [`LoginError::ProviderUnavailable`] if its signature cannot be
    /// checked now, [`LoginError::Storage`] if the sessions cannot be
    /// deleted.
    pub async fn execute(&self, logout_token: &str) -> Result<u64, LoginError> {
        let logout = self.provider.verify_logout_token(logout_token).await?;
        Ok(self
            .sessions
            .delete_for_provider_session(
                &logout.issuer,
                logout.subject.as_deref(),
                logout.session_id.as_deref(),
            )
            .await?)
    }
}

#[cfg(test)]
mod tests;
