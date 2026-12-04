//! Sends notifications to FCM and APNs devices through a push gateway,
//! which holds the app's credentials (ADR 0008):
//!
//! ```http
//! POST {PUSH_GATEWAY_URL}/v1/notifications
//! Authorization: Bearer {PUSH_GATEWAY_KEY}
//!
//! {"notifications": [{"transport": "fcm", "token": "…", "data": {…}}]}
//! ```
//!
//! answered with one result per notification, in their order:
//! `{"results": [{"status": "sent"}, {"status": "unreachable"}, …]}`.

use std::fmt;
use std::time::Duration;

use futures_util::{StreamExt, stream};

use application::ports::{PushMessage, PushOutcome};
use domain::Transport;
use serde::{Deserialize, Serialize};
use url::Url;

use super::notification_payload::NotificationPayload;

const HTTP_TIMEOUT: Duration = Duration::from_secs(30);

/// The most notifications one request carries.
pub(super) const BATCH: usize = 100;

/// How many requests are under way at once, so a slow gateway holds up a
/// large round less.
const CONCURRENCY: usize = 4;

pub struct GatewayClient {
    http: reqwest::Client,
    url: Url,
    /// Sent as a bearer token if set; a secret, never log it.
    key: Option<String>,
}

impl fmt::Debug for GatewayClient {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("GatewayClient")
            .field("url", &self.url.as_str())
            .field("key", &self.key.as_ref().map(|_| "…"))
            .finish_non_exhaustive()
    }
}

#[derive(Debug, thiserror::Error)]
pub enum GatewayConfigError {
    /// Credentials in the URL would end up in logs; the gateway takes
    /// `PUSH_GATEWAY_KEY` instead.
    #[error("PUSH_GATEWAY_URL is not an http or https URL without credentials")]
    InvalidUrl,
    #[error(transparent)]
    Client(#[from] reqwest::Error),
}

#[derive(Serialize)]
struct Request<'a> {
    notifications: Vec<GatewayNotification<'a>>,
}

#[derive(Serialize)]
struct GatewayNotification<'a> {
    transport: &'static str,
    token: &'a str,
    data: NotificationPayload,
}

#[derive(Deserialize)]
struct Response {
    results: Vec<GatewayResult>,
}

#[derive(Deserialize)]
#[serde(tag = "status", rename_all = "snake_case")]
enum GatewayResult {
    Sent,
    Unreachable,
    Failed,
    /// From a newer gateway; counts as failed.
    #[serde(other)]
    Unknown,
}

#[derive(Debug, thiserror::Error)]
enum GatewayError {
    #[error(transparent)]
    Http(#[from] reqwest::Error),
    #[error("the gateway answered {0}")]
    Status(reqwest::StatusCode),
    #[error("the gateway answered {got} results for {sent} notifications")]
    Results { sent: usize, got: usize },
}

impl GatewayClient {
    /// `base` is where the gateway is, such as `https://push.example`;
    /// `key` identifies this server to it, if it asks for one.
    ///
    /// # Errors
    ///
    /// [`GatewayConfigError`] if `base` is not an HTTP(S) URL or the HTTP
    /// client cannot be built.
    pub fn new(base: &str, key: Option<String>) -> Result<Self, GatewayConfigError> {
        let mut base = Url::parse(base).map_err(|_| GatewayConfigError::InvalidUrl)?;
        if !matches!(base.scheme(), "http" | "https")
            || base.cannot_be_a_base()
            || !base.username().is_empty()
            || base.password().is_some()
        {
            return Err(GatewayConfigError::InvalidUrl);
        }
        if !base.path().ends_with('/') {
            base.set_path(&format!("{}/", base.path()));
        }
        let url = base
            .join("v1/notifications")
            .map_err(|_| GatewayConfigError::InvalidUrl)?;
        let http = crate::http_client::builder(HTTP_TIMEOUT).build()?;
        Ok(Self { http, url, key })
    }

    /// Where requests go.
    #[must_use]
    pub fn url(&self) -> &Url {
        &self.url
    }

    /// Sends the messages in batches, several at once; the outcomes keep
    /// their order.
    pub(super) async fn send(&self, messages: &[&PushMessage]) -> Vec<PushOutcome> {
        // A stream of futures, unlike one that maps with a closure, is
        // `Send` for any lifetime, as `async_trait` needs.
        let sends: Vec<_> = messages
            .chunks(BATCH)
            .enumerate()
            .map(|(index, batch)| async move { (index, self.send_or_fail(batch).await) })
            .collect();
        let mut batches: Vec<(usize, Vec<PushOutcome>)> = stream::iter(sends)
            .buffer_unordered(CONCURRENCY)
            .collect()
            .await;
        batches.sort_unstable_by_key(|(index, _)| *index);
        batches
            .into_iter()
            .flat_map(|(_, outcomes)| outcomes)
            .collect()
    }

    async fn send_or_fail(&self, batch: &[&PushMessage]) -> Vec<PushOutcome> {
        match self.send_batch(batch).await {
            Ok(results) => results
                .into_iter()
                .map(|result| match result {
                    GatewayResult::Sent => PushOutcome::Sent,
                    GatewayResult::Unreachable => PushOutcome::Unreachable,
                    GatewayResult::Failed | GatewayResult::Unknown => PushOutcome::Failed,
                })
                .collect(),
            Err(error) => {
                tracing::warn!(
                    count = batch.len(),
                    error = ?error,
                    "cannot send notifications through the push gateway"
                );
                vec![PushOutcome::Failed; batch.len()]
            }
        }
    }

    async fn send_batch(&self, batch: &[&PushMessage]) -> Result<Vec<GatewayResult>, GatewayError> {
        let request = Request {
            notifications: batch
                .iter()
                .map(|message| GatewayNotification {
                    transport: transport_name(message.address.transport()),
                    token: message.address.token(),
                    data: NotificationPayload::from(&message.notification),
                })
                .collect(),
        };
        let mut post = self.http.post(self.url.clone()).json(&request);
        if let Some(key) = &self.key {
            post = post.bearer_auth(key);
        }
        let response = post.send().await?;
        if !response.status().is_success() {
            return Err(GatewayError::Status(response.status()));
        }
        let results = response.json::<Response>().await?.results;
        if results.len() != batch.len() {
            return Err(GatewayError::Results {
                sent: batch.len(),
                got: results.len(),
            });
        }
        Ok(results)
    }
}

fn transport_name(transport: Transport) -> &'static str {
    match transport {
        Transport::Fcm => "fcm",
        Transport::Apns => "apns",
        Transport::ApnsSandbox => "apns_sandbox",
        // The dispatcher sends these by Web Push.
        Transport::UnifiedPush => "unifiedpush",
    }
}

#[cfg(test)]
mod tests;
