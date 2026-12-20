//! `ProviderAccounts` adapter: deletes users through Keycloak's admin API
//! with a client of its own, `schplitt-accounts`, whose service account
//! may manage users (ADR 0004).

use std::fmt;
use std::time::Duration;

use application::ports::{ProviderAccountError, ProviderAccounts, ProviderIdentity};
use async_trait::async_trait;
use reqwest::StatusCode;
use reqwest::header::CONTENT_TYPE;
use serde::Deserialize;
use url::Url;

use super::KeycloakSetupError;

const HTTP_TIMEOUT: Duration = Duration::from_secs(10);

#[derive(Clone, PartialEq, Eq)]
pub struct KeycloakAccountsConfig {
    /// The realm's issuer, `https://host/realms/<realm>`; equals
    /// `OIDC_ISSUER`.
    pub issuer: String,
    pub client_id: String,
    pub client_secret: String,
}

impl fmt::Debug for KeycloakAccountsConfig {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("KeycloakAccountsConfig")
            .field("issuer", &self.issuer)
            .field("client_id", &self.client_id)
            .finish_non_exhaustive()
    }
}

pub struct KeycloakAccounts {
    pub(super) issuer: String,
    token_url: Url,
    /// `…/admin/realms/<realm>/users`.
    users_url: Url,
    /// `…/admin/realms/<realm>/clients`, for AI apps (ADR 0012).
    pub(super) clients_url: Url,
    /// `…/admin/realms/<realm>/identity-provider/instances`: the login
    /// providers (ADR 0002).
    pub(super) login_providers_url: Url,
    client_id: String,
    client_secret: String,
    pub(super) http: reqwest::Client,
}

#[derive(Deserialize)]
struct TokenResponse {
    access_token: String,
}

impl KeycloakAccounts {
    /// Nothing is fetched yet; that happens when an account is deleted.
    ///
    /// # Errors
    ///
    /// [`KeycloakSetupError::InvalidIssuer`] unless the issuer is an
    /// http(s) URL ending in `/realms/<realm>`,
    /// [`KeycloakSetupError::Http`] if the client cannot be built.
    pub fn new(config: KeycloakAccountsConfig) -> Result<Self, KeycloakSetupError> {
        let invalid = || KeycloakSetupError::InvalidIssuer(config.issuer.clone());
        let issuer = Url::parse(config.issuer.trim_end_matches('/')).map_err(|_| invalid())?;
        if !matches!(issuer.scheme(), "http" | "https") || !issuer.has_host() {
            return Err(invalid());
        }
        let segments: Vec<&str> = issuer.path_segments().ok_or_else(invalid)?.collect();
        let [prefix @ .., "realms", realm] = segments.as_slice() else {
            return Err(invalid());
        };
        let mut token_url = issuer.clone();
        token_url
            .path_segments_mut()
            .map_err(|()| invalid())?
            .extend(["protocol", "openid-connect", "token"]);
        let mut users_url = issuer.clone();
        users_url
            .path_segments_mut()
            .map_err(|()| invalid())?
            .clear()
            .extend(prefix)
            .extend(["admin", "realms", realm, "users"]);
        let mut clients_url = users_url.clone();
        clients_url
            .path_segments_mut()
            .map_err(|()| invalid())?
            .pop()
            .push("clients");
        let mut login_providers_url = users_url.clone();
        login_providers_url
            .path_segments_mut()
            .map_err(|()| invalid())?
            .pop()
            .extend(["identity-provider", "instances"]);
        Ok(Self {
            issuer: config.issuer,
            token_url,
            users_url,
            clients_url,
            login_providers_url,
            client_id: config.client_id,
            client_secret: config.client_secret,
            // A redirect could send the secret or the token elsewhere.
            http: crate::http_client::builder(HTTP_TIMEOUT)
                .redirect(reqwest::redirect::Policy::none())
                .build()?,
        })
    }

    /// The user in the admin API, or what is below them at `path`.
    pub(super) fn user_url(
        &self,
        identity: &ProviderIdentity,
        path: &[&str],
    ) -> Result<Url, ProviderAccountError> {
        let mut url = self.users_url.clone();
        url.path_segments_mut()
            .map_err(|()| ProviderAccountError("the users URL cannot have a path".into()))?
            .push(&identity.subject)
            .extend(path);
        Ok(url)
    }

    /// An access token of the service account (client credentials grant).
    pub(super) async fn token(&self) -> Result<String, ProviderAccountError> {
        let body = url::form_urlencoded::Serializer::new(String::new())
            .append_pair("grant_type", "client_credentials")
            .append_pair("client_id", &self.client_id)
            .append_pair("client_secret", &self.client_secret)
            .finish();
        let response = self
            .http
            .post(self.token_url.clone())
            .header(CONTENT_TYPE, "application/x-www-form-urlencoded")
            .body(body)
            .send()
            .await
            .map_err(unreachable_provider)?;
        if !response.status().is_success() {
            return Err(ProviderAccountError(format!(
                "token endpoint answered {}",
                response.status()
            )));
        }
        let token: TokenResponse = response.json().await.map_err(unreachable_provider)?;
        Ok(token.access_token)
    }
}

/// Without the error's URL, which names the user.
pub(super) fn unreachable_provider(error: reqwest::Error) -> ProviderAccountError {
    ProviderAccountError(error.without_url().to_string())
}

#[async_trait]
impl ProviderAccounts for KeycloakAccounts {
    fn manages(&self, identity: &ProviderIdentity) -> bool {
        identity.issuer == self.issuer
    }

    async fn delete(&self, identity: &ProviderIdentity) -> Result<(), ProviderAccountError> {
        let token = self.token().await?;
        let url = self.user_url(identity, &[])?;
        let response = self
            .http
            .delete(url)
            .bearer_auth(token)
            .send()
            .await
            .map_err(unreachable_provider)?;
        match response.status() {
            status if status.is_success() => Ok(()),
            // Deleted already, e.g. by an admin.
            StatusCode::NOT_FOUND => Ok(()),
            status => Err(ProviderAccountError(format!(
                "deleting the user answered {status}"
            ))),
        }
    }
}

#[cfg(test)]
mod tests;
