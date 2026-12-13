//! `AgentClientDirectory` adapter: what Keycloak knows about an AI app's
//! client, read with the service account of `schplitt-accounts`, which
//! may view clients for this (ADR 0012).

use std::collections::BTreeSet;

use application::ports::AgentClientDirectory;
use async_trait::async_trait;
use domain::AgentClientInfo;
use serde::Deserialize;
use url::Url;

use super::KeycloakAccounts;

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ClientRepresentation {
    client_id: String,
    name: Option<String>,
    #[serde(default)]
    redirect_uris: Vec<String>,
}

#[async_trait]
impl AgentClientDirectory for KeycloakAccounts {
    async fn describe(&self, client_id: &str) -> Option<AgentClientInfo> {
        let token = match self.token().await {
            Ok(token) => token,
            Err(error) => {
                tracing::warn!(%error, "cannot ask Keycloak about an AI app");
                return None;
            }
        };
        let mut url = self.clients_url.clone();
        url.query_pairs_mut().append_pair("clientId", client_id);
        let response = self.http.get(url).bearer_auth(token).send().await;
        let clients: Vec<ClientRepresentation> = match response {
            Ok(response) if response.status().is_success() => response.json().await.ok()?,
            Ok(response) => {
                tracing::warn!(status = %response.status(), "Keycloak does not describe AI apps");
                return None;
            }
            Err(error) => {
                tracing::warn!(error = %error.without_url(), "cannot ask Keycloak about an AI app");
                return None;
            }
        };
        let client = clients
            .into_iter()
            .find(|client| client.client_id == client_id)?;
        Some(describe(
            client_id,
            client.name.as_deref(),
            &client.redirect_uris,
        ))
    }
}

/// The client's name, or what the client ID tells, and the hosts its
/// tokens go to: the redirect URIs' hosts, which a user can check.
fn describe(client_id: &str, name: Option<&str>, redirect_uris: &[String]) -> AgentClientInfo {
    let fallback = AgentClientInfo::from_client_id(client_id);
    let hosts: BTreeSet<String> = redirect_uris
        .iter()
        .filter_map(|uri| Url::parse(uri).ok())
        .filter_map(|url| url.host_str().map(str::to_owned))
        .collect();
    let origin = if hosts.is_empty() {
        fallback.origin
    } else {
        Some(shorten(
            &hosts.into_iter().collect::<Vec<_>>().join(", "),
            255,
        ))
    };
    AgentClientInfo {
        name: name
            .map(str::trim)
            .filter(|name| !name.is_empty())
            .map_or(fallback.name, |name| shorten(name, 200)),
        origin,
        return_addresses: redirect_uris.to_vec(),
    }
}

fn shorten(text: &str, chars: usize) -> String {
    text.chars().take(chars).collect()
}

#[cfg(test)]
mod tests;
