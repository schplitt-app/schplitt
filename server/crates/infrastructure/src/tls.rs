//! TLS for outgoing HTTPS requests, such as fetching the provider's keys.

/// rustls needs one crypto provider per process. We use ring: it builds with
/// a plain C compiler and works in static musl binaries. Safe to call more
/// than once; later calls keep the provider that is already installed.
pub fn install_crypto_provider() {
    // An error only means a provider is installed already.
    let _ = rustls::crypto::ring::default_provider().install_default();
}
