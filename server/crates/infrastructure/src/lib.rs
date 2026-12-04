//! Adapters for the ports defined in `application`: `PostgreSQL` via `SQLx`,
//! exchange rates, receipt storage, push delivery, OIDC and Keycloak's admin API.

pub mod ecb;
mod http_client;
pub mod keycloak;
pub mod oidc;
pub mod postgres;
pub mod push;
mod random_token;
pub mod s3;
pub mod tls;
