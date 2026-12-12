//! Keycloak's admin API, for what plain OIDC cannot do: deleting a user's
//! account (ADR 0004), and telling where an AI app's tokens go (ADR 0012).

mod agent_client_directory;
mod provider_accounts;

pub use provider_accounts::{KeycloakAccounts, KeycloakAccountsConfig};

#[derive(Debug, thiserror::Error)]
pub enum KeycloakSetupError {
    #[error("the issuer must look like https://host/realms/<realm>, got {0:?}")]
    InvalidIssuer(String),
    #[error("cannot build the HTTP client")]
    Http(#[from] reqwest::Error),
}
