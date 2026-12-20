//! `CredentialDirectory` adapter: how a user can sign in, from Keycloak's
//! admin API, read with the service account of `schplitt-accounts` (ADR 0002).

use application::ports::{
    AuthorizationParameters, Credential, CredentialDirectory, Credentials, ProviderAccountError,
    ProviderAccounts, ProviderIdentity,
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
const PASSWORD: &str = "password";
/// An authenticator app with one-time codes.
const TOTP: &str = "otp";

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

impl CredentialRepresentation {
    /// `None` without an ID Schplitt can name in a deletion.
    fn describe(&self) -> Option<Credential> {
        Some(Credential {
            id: Uuid::parse_str(&self.id).ok()?,
            name: self
                .user_label
                .clone()
                .filter(|label| !label.trim().is_empty()),
            created_at: self.created_date.and_then(DateTime::from_timestamp_millis),
        })
    }
}

#[async_trait]
impl CredentialDirectory for KeycloakAccounts {
    async fn credentials(
        &self,
        identity: &ProviderIdentity,
    ) -> Result<Option<Credentials>, ProviderAccountError> {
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
        let of_kind = |kind: &str| {
            credentials
                .iter()
                .filter(|credential| credential.kind == kind)
                .filter_map(CredentialRepresentation::describe)
                .collect()
        };
        Ok(Some(Credentials {
            has_password: credentials.iter().any(|c| c.kind == PASSWORD),
            passkeys: of_kind(PASSKEY),
            totp_apps: of_kind(TOTP),
        }))
    }

    fn deletion(&self, credential: Uuid) -> AuthorizationParameters {
        AuthorizationParameters::new("kc_action", &format!("delete_credential:{credential}"))
    }
}

#[cfg(test)]
mod tests;
