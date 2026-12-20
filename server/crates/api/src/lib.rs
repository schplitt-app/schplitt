//! HTTP adapter: thin Axum handlers that translate between HTTP and the
//! application use cases. No business logic lives here.

pub mod extractors;
mod filter_query;
pub mod openapi;
pub mod origin_check;
mod page;
pub mod problem_details;
pub mod rate_limiter;
pub mod routes;
pub mod state;
pub mod trusted_proxies;
pub mod web_app_policy;
pub mod web_config;
mod web_cookie;

pub use rate_limiter::{ClientAddress, RateLimiter, UserRateLimiter};
pub use routes::asset_links::{AndroidApp, AndroidAppError};
pub use routes::auth_config::AppSignInConfig;
pub use routes::legal_links::{LegalLinks, WebPageError, web_page};
pub use routes::push_config::PushConfig;
pub use routes::{openapi, router};
pub use state::AppState;
pub use trusted_proxies::{InvalidProxy, TrustedProxies};
pub use web_app_policy::web_app_policy;
pub use web_config::{WebConfig, WebConfigError};
