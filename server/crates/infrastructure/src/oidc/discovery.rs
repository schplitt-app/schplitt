//! The provider's discovery document (OIDC Discovery 1.0) and the
//! HTTP client for talking to the provider.

use std::time::Duration;

use serde::Deserialize;
use serde::de::DeserializeOwned;

const HTTP_TIMEOUT: Duration = Duration::from_secs(10);

/// The part of the discovery document needed to verify the apps' access
/// tokens; the web sign-in reads the document through `openidconnect`.
#[derive(Debug, Deserialize)]
pub(super) struct Discovery {
    pub(super) jwks_uri: String,
}

/// Follows no redirects, as `openidconnect` advises: a redirect could send
/// the client secret or codes to another host, and a misconfigured issuer
/// should fail instead of being followed somewhere else.
pub(super) fn http_client() -> Result<reqwest::Client, reqwest::Error> {
    crate::tls::install_crypto_provider();
    reqwest::Client::builder()
        .timeout(HTTP_TIMEOUT)
        .redirect(reqwest::redirect::Policy::none())
        .build()
}

/// Fetches the discovery document and checks that it names `issuer`, so a
/// misconfigured URL cannot make us trust another provider's keys.
pub(super) async fn discover(http: &reqwest::Client, issuer: &str) -> Result<Discovery, String> {
    #[derive(Deserialize)]
    struct Named {
        issuer: String,
    }

    let url = format!(
        "{}/.well-known/openid-configuration",
        issuer.trim_end_matches('/')
    );
    let document: serde_json::Value = get_json(http, &url).await?;
    let named = Named::deserialize(&document).map_err(|error| error.to_string())?;
    if named.issuer != issuer {
        return Err(format!("discovery document names issuer {}", named.issuer));
    }
    Discovery::deserialize(&document).map_err(|error| error.to_string())
}

pub(super) async fn get_json<T: DeserializeOwned>(
    http: &reqwest::Client,
    url: &str,
) -> Result<T, String> {
    http.get(url)
        .send()
        .await
        .and_then(reqwest::Response::error_for_status)
        .map_err(|error| error.to_string())?
        .json()
        .await
        .map_err(|error| error.to_string())
}
