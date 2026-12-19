//! Use case: start signing in to the web app at the identity provider, or
//! send the browser there to add or delete a passkey (ADR 0002).

use std::sync::Arc;

use crate::ports::{AuthorizationParameters, AuthorizationRequest, IdentityProvider, LoginError};

pub struct StartLogin {
    provider: Arc<dyn IdentityProvider>,
    /// What makes the provider offer to add a passkey; `None` if it is not
    /// set up (`OIDC_ADD_PASSKEY_PARAMS`).
    add_passkey: Option<AuthorizationParameters>,
}

impl StartLogin {
    #[must_use]
    pub fn new(
        provider: Arc<dyn IdentityProvider>,
        add_passkey: Option<AuthorizationParameters>,
    ) -> Self {
        Self {
            provider,
            add_passkey,
        }
    }

    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn execute(&self) -> Result<AuthorizationRequest, LoginError> {
        self.provider.authorization_request(None).await
    }

    /// An attempt in which the provider asks the user, once signed in
    /// there, to add a passkey. `None` if this server has not set that up.
    ///
    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn add_passkey(&self) -> Result<Option<AuthorizationRequest>, LoginError> {
        let Some(parameters) = &self.add_passkey else {
            return Ok(None);
        };
        self.change_passkeys(parameters).await.map(Some)
    }

    /// An attempt in which the provider does what `parameters` ask for,
    /// such as deleting a passkey, once the user is signed in there.
    ///
    /// # Errors
    ///
    /// [`LoginError::ProviderUnavailable`] if the provider cannot be reached.
    pub async fn change_passkeys(
        &self,
        parameters: &AuthorizationParameters,
    ) -> Result<AuthorizationRequest, LoginError> {
        self.provider.authorization_request(Some(parameters)).await
    }
}
