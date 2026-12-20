//! `LinkedAccountDirectory` adapter: the login providers of the realm
//! (Keycloak's identity brokering) and the user's accounts there, through
//! Keycloak's admin API with the service account of `schplitt-accounts`
//! (ADR 0002).

use application::ports::{
    AccountLink, AuthorizationParameters, LinkedAccountDirectory, LoginProvider,
    ProviderAccountError, ProviderAccounts, ProviderIdentity, is_login_provider_alias,
};
use async_trait::async_trait;
use reqwest::StatusCode;
use serde::Deserialize;
use serde::de::DeserializeOwned;
use url::Url;

use super::KeycloakAccounts;
use super::provider_accounts::unreachable_provider;

/// What is below the user in the admin API.
const LINKS: &str = "federated-identity";

/// Only what the list needs; the configuration stays unread.
#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ProviderRepresentation {
    alias: String,
    display_name: Option<String>,
    #[serde(default)]
    enabled: bool,
    /// People can link it, but not sign in with it.
    #[serde(default)]
    link_only: bool,
    /// Not on the login page, so nobody finds it there.
    #[serde(default)]
    hide_on_login: bool,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct LinkRepresentation {
    identity_provider: String,
    user_name: Option<String>,
}

impl KeycloakAccounts {
    async fn read<T: DeserializeOwned>(
        &self,
        url: Url,
        what: &str,
    ) -> Result<T, ProviderAccountError> {
        let token = self.token().await?;
        let response = self
            .http
            .get(url)
            .bearer_auth(token)
            .send()
            .await
            .map_err(unreachable_provider)?;
        if !response.status().is_success() {
            return Err(ProviderAccountError(format!(
                "listing {what} answered {}",
                response.status()
            )));
        }
        response.json().await.map_err(unreachable_provider)
    }
}

/// The name without what is only blank.
fn named(name: Option<String>) -> Option<String> {
    name.filter(|name| !name.trim().is_empty())
}

#[async_trait]
impl LinkedAccountDirectory for KeycloakAccounts {
    /// Needs the role `view-identity-providers`.
    async fn login_providers(&self) -> Result<Vec<LoginProvider>, ProviderAccountError> {
        // The brief representation leaves out `linkOnly`.
        let url = self.login_providers_url.clone();
        let providers: Vec<ProviderRepresentation> = self.read(url, "login providers").await?;
        Ok(providers
            .into_iter()
            .filter(|provider| provider.enabled && !provider.link_only && !provider.hide_on_login)
            .filter(|provider| is_login_provider_alias(&provider.alias))
            .map(|provider| LoginProvider {
                name: named(provider.display_name).unwrap_or_else(|| provider.alias.clone()),
                alias: provider.alias,
            })
            .collect())
    }

    async fn links(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Option<Vec<AccountLink>>, ProviderAccountError> {
        if !self.manages(identity) {
            return Ok(None);
        }
        let url = self.user_url(identity, &[LINKS])?;
        let links: Vec<LinkRepresentation> = self.read(url, "the user's linked accounts").await?;
        Ok(Some(
            links
                .into_iter()
                .map(|link| AccountLink {
                    provider: link.identity_provider,
                    account: named(link.user_name),
                })
                .collect(),
        ))
    }

    async fn unlink(
        &self,
        identity: &ProviderIdentity,
        provider: &str,
    ) -> Result<(), ProviderAccountError> {
        let token = self.token().await?;
        let response = self
            .http
            .delete(self.user_url(identity, &[LINKS, provider])?)
            .bearer_auth(token)
            .send()
            .await
            .map_err(unreachable_provider)?;
        match response.status() {
            status if status.is_success() => Ok(()),
            // Unlinked already, e.g. in another tab.
            StatusCode::NOT_FOUND => Ok(()),
            status => Err(ProviderAccountError(format!(
                "unlinking an account answered {status}"
            ))),
        }
    }

    fn linking(&self, provider: &str) -> AuthorizationParameters {
        AuthorizationParameters::new("kc_action", &format!("idp_link:{provider}"))
    }
}

#[cfg(test)]
mod tests;
