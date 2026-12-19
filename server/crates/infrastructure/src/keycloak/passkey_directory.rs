//! `PasskeyDirectory` adapter: a user's passkeys from Keycloak's admin
//! API, read with the service account of `schplitt-accounts` (ADR 0002).

use application::ports::{
    AuthorizationParameters, Passkey, PasskeyDirectory, ProviderAccountError, ProviderAccounts,
    ProviderIdentity,
};
use async_trait::async_trait;
use chrono::DateTime;
use serde::Deserialize;
use uuid::Uuid;

use super::KeycloakAccounts;
use super::provider_accounts::unreachable_provider;

/// Keycloak's type of passkeys that replace the password; `webauthn` is a
/// second factor.
const PASSKEY: &str = "webauthn-passwordless";

/// Only what the list shows; `credentialData` stays unread.
#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct CredentialRepresentation {
    id: String,
    #[serde(rename = "type")]
    kind: String,
    user_label: Option<String>,
    /// Milliseconds since 1970.
    created_date: Option<i64>,
}

#[async_trait]
impl PasskeyDirectory for KeycloakAccounts {
    async fn passkeys(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Option<Vec<Passkey>>, ProviderAccountError> {
        if !self.manages(identity) {
            return Ok(None);
        }
        let token = self.token().await?;
        let url = self.user_url(identity, &["credentials"])?;
        let response = self
            .http
            .get(url)
            .bearer_auth(token)
            .send()
            .await
            .map_err(unreachable_provider)?;
        if !response.status().is_success() {
            return Err(ProviderAccountError(format!(
                "listing the user's credentials answered {}",
                response.status()
            )));
        }
        let credentials: Vec<CredentialRepresentation> =
            response.json().await.map_err(unreachable_provider)?;
        Ok(Some(
            credentials
                .into_iter()
                .filter(|credential| credential.kind == PASSKEY)
                .filter_map(|credential| {
                    Some(Passkey {
                        id: Uuid::parse_str(&credential.id).ok()?,
                        name: credential
                            .user_label
                            .filter(|label| !label.trim().is_empty()),
                        created_at: credential
                            .created_date
                            .and_then(DateTime::from_timestamp_millis),
                    })
                })
                .collect(),
        ))
    }

    fn deletion(&self, passkey: Uuid) -> AuthorizationParameters {
        AuthorizationParameters::new("kc_action", &format!("delete_credential:{passkey}"))
    }
}

#[cfg(test)]
mod tests;
