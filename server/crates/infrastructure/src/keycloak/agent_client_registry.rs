//! `AgentClientRegistry` adapter: the clients AI apps registered
//! themselves at Keycloak (dynamic client registration, ADR 0012), read
//! and deleted with the service account of `schplitt-accounts`, which may
//! manage clients for this.
//!
//! Keycloak gives such clients a random UUID as their client ID and,
//! through the realm's policy for anonymous registrations, asks for
//! consent. Clients from the realm file have names, those from a client ID
//! metadata document a URL, and service accounts no consent: none of them
//! counts.

use application::ports::{AgentClientRegistry, AgentClientRegistryError, RegisteredAgentClient};
use async_trait::async_trait;
use reqwest::StatusCode;
use serde::Deserialize;
use url::Url;
use uuid::Uuid;

use super::KeycloakAccounts;

/// Clients asked for at once.
const PAGE: usize = 100;

/// Pages read at most, beyond any limit a realm has.
const MOST_PAGES: usize = 100;

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ClientRepresentation {
    id: String,
    client_id: String,
    #[serde(default)]
    consent_required: bool,
    #[serde(default)]
    service_accounts_enabled: bool,
    #[serde(default)]
    bearer_only: bool,
}

impl ClientRepresentation {
    fn self_registered(&self) -> bool {
        Uuid::parse_str(&self.client_id).is_ok()
            && self.consent_required
            && !self.service_accounts_enabled
            && !self.bearer_only
    }
}

#[derive(Deserialize)]
struct Count {
    count: u64,
}

fn failed(error: impl std::fmt::Display) -> AgentClientRegistryError {
    AgentClientRegistryError(error.to_string())
}

fn unreachable(error: reqwest::Error) -> AgentClientRegistryError {
    failed(error.without_url())
}

impl KeycloakAccounts {
    fn client_url(&self, id: &str, rest: &[&str]) -> Result<Url, AgentClientRegistryError> {
        let mut url = self.clients_url.clone();
        url.path_segments_mut()
            .map_err(|()| failed("the clients URL cannot have a path"))?
            .push(id)
            .extend(rest);
        Ok(url)
    }

    async fn count(&self, token: &str, url: Url) -> Result<u64, AgentClientRegistryError> {
        let response = self
            .http
            .get(url)
            .bearer_auth(token)
            .send()
            .await
            .map_err(unreachable)?;
        if !response.status().is_success() {
            return Err(failed(format!(
                "counting sessions answered {}",
                response.status()
            )));
        }
        Ok(response.json::<Count>().await.map_err(unreachable)?.count)
    }
}

#[async_trait]
impl AgentClientRegistry for KeycloakAccounts {
    async fn self_registered(
        &self,
    ) -> Result<Vec<RegisteredAgentClient>, AgentClientRegistryError> {
        let token = self.token().await.map_err(failed)?;
        let mut found = Vec::new();
        for page in 0..MOST_PAGES {
            let mut url = self.clients_url.clone();
            url.query_pairs_mut()
                .append_pair("first", &(page * PAGE).to_string())
                .append_pair("max", &PAGE.to_string());
            let response = self
                .http
                .get(url)
                .bearer_auth(&token)
                .send()
                .await
                .map_err(unreachable)?;
            if !response.status().is_success() {
                return Err(failed(format!(
                    "listing clients answered {}",
                    response.status()
                )));
            }
            let clients: Vec<ClientRepresentation> = response.json().await.map_err(unreachable)?;
            let last = clients.len() < PAGE;
            found.extend(
                clients
                    .into_iter()
                    .filter(ClientRepresentation::self_registered)
                    .map(|client| RegisteredAgentClient {
                        id: client.id,
                        client_id: client.client_id,
                    }),
            );
            if last {
                break;
            }
        }
        Ok(found)
    }

    async fn signed_in(
        &self,
        client: &RegisteredAgentClient,
    ) -> Result<bool, AgentClientRegistryError> {
        let token = self.token().await.map_err(failed)?;
        let sessions = self
            .count(&token, self.client_url(&client.id, &["session-count"])?)
            .await?;
        let offline = self
            .count(
                &token,
                self.client_url(&client.id, &["offline-session-count"])?,
            )
            .await?;
        Ok(sessions + offline > 0)
    }

    async fn delete(&self, client: &RegisteredAgentClient) -> Result<(), AgentClientRegistryError> {
        let token = self.token().await.map_err(failed)?;
        let response = self
            .http
            .delete(self.client_url(&client.id, &[])?)
            .bearer_auth(token)
            .send()
            .await
            .map_err(unreachable)?;
        match response.status() {
            status if status.is_success() => Ok(()),
            StatusCode::NOT_FOUND => Ok(()),
            StatusCode::FORBIDDEN => Err(failed(
                "deleting the client answered 403; schplitt-accounts needs the role manage-clients",
            )),
            status => Err(failed(format!("deleting the client answered {status}"))),
        }
    }
}

#[cfg(test)]
mod tests;
