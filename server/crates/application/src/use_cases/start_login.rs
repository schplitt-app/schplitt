//! Use case: start signing in to the web app at the identity provider, or
//! send the browser there to change something about the account (ADR 0002).

use std::sync::Arc;

use crate::ports::{
    AccountAction, AccountActions, AuthorizationParameters, AuthorizationRequest, IdentityProvider,
    LoginError,
};

pub struct StartLogin {
    provider: Arc<dyn IdentityProvider>,
    actions: AccountActions,
}

impl StartLogin {
    /// `actions` is what this server lets people change at the provider.
    #[must_use]
    pub fn new(provider: Arc<dyn IdentityProvider>, actions: AccountActions) -> Self {
        Self { provider, actions }
    }

    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn execute(&self) -> Result<AuthorizationRequest, LoginError> {
        self.provider.authorization_request(None).await
    }

    /// An attempt in which the provider lets the user do `action`, once
    /// signed in there. `None` if this server has not set that up.
    ///
    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn action(
        &self,
        action: AccountAction,
    ) -> Result<Option<AuthorizationRequest>, LoginError> {
        let Some(parameters) = self.actions.parameters(action) else {
            return Ok(None);
        };
        self.with_parameters(parameters).await.map(Some)
    }

    /// An attempt in which the provider does what `parameters` ask for,
    /// such as deleting a passkey, once the user is signed in there.
    ///
    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn with_parameters(
        &self,
        parameters: &AuthorizationParameters,
    ) -> Result<AuthorizationRequest, LoginError> {
        self.provider.authorization_request(Some(parameters)).await
    }
}
