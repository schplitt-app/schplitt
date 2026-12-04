//! Push gateway (ADR 0008): holds the FCM and APNs credentials
//! of an app and delivers the notifications Schplitt servers send it.

pub mod apns_client;
pub mod client_address;
pub mod fcm_client;
pub mod gateway_router;
pub mod health_probe;
pub mod notification;
pub mod push_dispatcher;
pub mod sender_limits;
pub mod server_keys;
pub mod signing_key;

/// rustls needs one crypto provider per process; like the server, the
/// gateway uses ring. Later calls keep the provider already installed.
pub fn install_crypto_provider() {
    // An error only means a provider is installed already.
    let _ = rustls::crypto::ring::default_provider().install_default();
}
