//! Use case: start signing in to the web app at the identity provider.

use std::sync::Arc;

use crate::ports::{AuthorizationRequest, IdentityProvider, LoginError};

pub struct StartLogin {
    provider: Arc<dyn IdentityProvider>,
}

impl StartLogin {
    #[must_use]
    pub fn new(provider: Arc<dyn IdentityProvider>) -> Self {
        Self { provider }
    }

    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn execute(&self) -> Result<AuthorizationRequest, LoginError> {
        self.provider.authorization_request().await
    }
}
