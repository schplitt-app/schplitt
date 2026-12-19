//! Use case: the provider sends the browser back after the user added a
//! passkey there (ADR 0002). Checks whose account it belongs to.

use std::sync::Arc;

use crate::ports::{IdentityProvider, LoginError, PendingLogin, SessionRepository};

pub struct FinishAddingPasskey {
    provider: Arc<dyn IdentityProvider>,
    sessions: Arc<dyn SessionRepository>,
}

impl FinishAddingPasskey {
    #[must_use]
    pub fn new(provider: Arc<dyn IdentityProvider>, sessions: Arc<dyn SessionRepository>) -> Self {
        Self { provider, sessions }
    }

    /// Whether the passkey belongs to the user of `session`. The browser
    /// may be signed in at the provider with someone else's account, which
    /// then got the passkey. The session stays as it is either way.
    ///
    /// # Errors
    ///
    /// [`LoginError::Rejected`] if the provider rejects the code,
    /// [`LoginError::ProviderUnavailable`] if it cannot be reached,
    /// [`LoginError::Storage`] if the session cannot be read.
    pub async fn execute(
        &self,
        code: &str,
        pending: &PendingLogin,
        session: &str,
    ) -> Result<bool, LoginError> {
        let identity = self.provider.redeem(code, pending).await?.identity;
        Ok(self
            .sessions
            .is_of_identity(session, &identity.issuer, &identity.subject)
            .await?)
    }
}
