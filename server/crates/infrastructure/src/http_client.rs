//! What every outgoing HTTP request of the server has in common.

use std::time::Duration;

/// A client builder with rustls on ring, the server's user agent and a
/// timeout for whole requests.
pub(crate) fn builder(timeout: Duration) -> reqwest::ClientBuilder {
    crate::tls::install_crypto_provider();
    reqwest::Client::builder()
        .timeout(timeout)
        .user_agent(concat!("schplitt/", env!("CARGO_PKG_VERSION")))
}
