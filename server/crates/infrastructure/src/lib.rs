//! Adapters for the ports defined in `application`: `PostgreSQL` via `SQLx`,
//! exchange rates, receipt storage, push delivery, OIDC, Keycloak's admin API
//! and mail over SMTP.

pub mod category_templates;
pub mod ecb;
mod http_client;
pub mod image;
pub mod keycloak;
pub mod oidc;
pub mod postgres;
pub mod push;
mod random_token;
pub mod s3;
pub mod smtp;
pub mod tls;
