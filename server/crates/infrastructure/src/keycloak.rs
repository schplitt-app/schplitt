//! Keycloak's admin API, for what plain OIDC cannot do: deleting a user's
//! account (ADR 0004), how a user can sign in (ADR 0002), telling where an AI app's tokens go and deleting
//! the clients of AI apps nobody connected (ADR 0012).

mod agent_client_directory;
mod agent_client_registry;
mod credential_directory;
mod linked_account_directory;
mod provider_accounts;

pub use provider_accounts::{KeycloakAccounts, KeycloakAccountsConfig};

#[derive(Debug, thiserror::Error)]
pub enum KeycloakSetupError {
    #[error("the issuer must look like https://host/realms/<realm>, got {0:?}")]
    InvalidIssuer(String),
    #[error("cannot build the HTTP client")]
    Http(#[from] reqwest::Error),
}
