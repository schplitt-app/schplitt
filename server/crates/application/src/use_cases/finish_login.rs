//! Use case: finish signing in when the identity provider sends the browser
//! back, and start a web session (ADR 0002).

use std::sync::Arc;

use crate::ports::{IdentityProvider, LoginError, PendingLogin, SessionRepository, SessionToken};
use crate::use_cases::IdentifyUser;

pub struct FinishLogin {
    provider: Arc<dyn IdentityProvider>,
    identify_user: Arc<IdentifyUser>,
    sessions: Arc<dyn SessionRepository>,
}

impl FinishLogin {
    #[must_use]
    pub fn new(
        provider: Arc<dyn IdentityProvider>,
        identify_user: Arc<IdentifyUser>,
        sessions: Arc<dyn SessionRepository>,
    ) -> Self {
        Self {
            provider,
            identify_user,
            sessions,
        }
    }

    /// Checks that the callback belongs to the attempt this browser started,
    /// redeems the code and starts a new session. A session the browser
    /// still had ends, so no token from before the sign-in stays valid.
    ///
    /// # Errors
    ///
    /// [`LoginError::Rejected`] if the state does not match, the provider
    /// rejects the code or an admin declined the account, [`LoginError::ProviderUnavailable`] if it cannot be
    /// reached, [`LoginError::Storage`] if the user or session cannot be
    /// stored.
    pub async fn execute(
        &self,
        code: &str,
        state: &str,
        pending: &PendingLogin,
        previous_session: Option<&str>,
    ) -> Result<SessionToken, LoginError> {
        if state != pending.state {
            return Err(LoginError::Rejected(
                "state does not match the attempt".to_owned(),
            ));
        }
        let login = self.provider.redeem(code, pending).await?;
        let user = self
            .identify_user
            .execute(&login.identity)
            .await?
            .ok_or_else(|| LoginError::Rejected("an admin declined the account".to_owned()))?;
        if let Some(previous) = previous_session {
            self.sessions.delete(previous).await?;
        }
        Ok(self.sessions.create(user.id, &login.id_token).await?)
    }
}

#[cfg(test)]
mod tests;
