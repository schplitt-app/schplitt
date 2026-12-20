//! Sends notifications to UnifiedPush devices by Web Push: an encrypted
//! message (RFC 8291) with the server's VAPID signature (RFC 8292), posted
//! to the endpoint the device's distributor chose (ADR 0008).

use std::sync::Arc;
use std::time::Duration;

use application::ports::{PushMessage, PushOutcome};
use chrono::Utc;
use futures_util::{StreamExt, stream};
use reqwest::StatusCode;
use reqwest::header::{AUTHORIZATION, CONTENT_ENCODING, CONTENT_TYPE};
use reqwest::redirect::Policy;
use ring::rand::SystemRandom;
use url::Url;

use super::notification_payload::NotificationPayload;
use super::public_resolver::PublicResolver;
use super::vapid_key::VapidKey;
use super::web_push_encryption::{EncryptionError, encrypt};

const HTTP_TIMEOUT: Duration = Duration::from_secs(10);

/// How many messages are under way at once.
const CONCURRENCY: usize = 16;

/// How long, in seconds, the push service keeps a message for a device
/// that is offline: a day, after which it is no longer news.
const TIME_TO_LIVE: &str = "86400";

pub struct WebPushClient {
    http: reqwest::Client,
    resolver: PublicResolver,
    key: Arc<VapidKey>,
    /// A contact for operators of push services: the server's URL, if it
    /// is HTTPS, as RFC 8292 asks.
    subject: Option<String>,
    rng: SystemRandom,
}

#[derive(Debug, thiserror::Error)]
enum WebPushError {
    #[error("the endpoint is not a URL")]
    Endpoint(#[from] url::ParseError),
    #[error("the endpoint's address is not public")]
    PrivateAddress,
    #[error("the device has no Web Push keys")]
    NoKeys,
    #[error(transparent)]
    Encryption(#[from] EncryptionError),
    #[error("cannot sign the VAPID token")]
    Signing,
    #[error("cannot encode the message: {0}")]
    Encoding(#[from] serde_json::Error),
    /// Without the URL, which holds the device's token.
    #[error(transparent)]
    Http(reqwest::Error),
}

impl WebPushError {
    /// Whether the same message would fail again, so that trying it once
    /// more is of no use.
    fn is_permanent(&self) -> bool {
        match self {
            Self::Endpoint(_)
            | Self::PrivateAddress
            | Self::NoKeys
            | Self::Encryption(_)
            | Self::Encoding(_) => true,
            // A name that resolves to no public address may be a lookup
            // that failed in part, so it is worth another attempt.
            Self::Signing | Self::Http(_) => false,
        }
    }
}

impl WebPushClient {
    /// `subject` is a contact for operators of push services, such as the
    /// server's public URL; it is left out unless it is an HTTPS URL.
    ///
    /// # Errors
    ///
    /// If the HTTP client cannot be built.
    pub fn new(
        key: Arc<VapidKey>,
        subject: String,
        resolver: PublicResolver,
    ) -> Result<Self, reqwest::Error> {
        let http = crate::http_client::builder(HTTP_TIMEOUT)
            // A redirect or proxy would reach addresses the resolver did
            // not check.
            .redirect(Policy::none())
            .no_proxy()
            .dns_resolver(Arc::new(resolver.clone()))
            .build()?;
        let subject = Url::parse(&subject)
            .is_ok_and(|url| url.scheme() == "https")
            .then_some(subject);
        Ok(Self {
            http,
            resolver,
            key,
            subject,
            rng: SystemRandom::new(),
        })
    }

    /// Sends the messages, several at once; the outcomes keep their order.
    pub(super) async fn send(&self, messages: &[&PushMessage]) -> Vec<PushOutcome> {
        // Futures do nothing until polled, so at most CONCURRENCY run;
        // unordered, so a slow endpoint holds up no others. A stream of
        // them, unlike one that maps with a closure, is `Send` for any
        // lifetime, as `async_trait` needs.
        let sends: Vec<_> = messages
            .iter()
            .enumerate()
            .map(|(index, message)| async move { (index, self.send_one(message).await) })
            .collect();
        let mut outcomes: Vec<(usize, PushOutcome)> = stream::iter(sends)
            .buffer_unordered(CONCURRENCY)
            .collect()
            .await;
        outcomes.sort_unstable_by_key(|(index, _)| *index);
        outcomes.into_iter().map(|(_, outcome)| outcome).collect()
    }

    async fn send_one(&self, message: &PushMessage) -> PushOutcome {
        match self.try_send(message).await {
            Ok(outcome) => outcome,
            Err(error) => {
                tracing::warn!(
                    device = %message.device,
                    error = ?error,
                    "cannot send a Web Push message"
                );
                if error.is_permanent() {
                    PushOutcome::Rejected
                } else {
                    PushOutcome::Failed
                }
            }
        }
    }

    async fn try_send(&self, message: &PushMessage) -> Result<PushOutcome, WebPushError> {
        let endpoint = Url::parse(message.address.token())?;
        if !self.resolver.allows(&endpoint) {
            return Err(WebPushError::PrivateAddress);
        }
        let keys = message
            .address
            .web_push_keys()
            .ok_or(WebPushError::NoKeys)?;
        let plaintext = serde_json::to_vec(&NotificationPayload::from(&message.notification))?;
        let body = encrypt(&plaintext, keys, &self.rng)?;
        let authorization = self
            .key
            .authorization(
                &endpoint.origin().ascii_serialization(),
                self.subject.as_deref(),
                Utc::now(),
            )
            .map_err(|_| WebPushError::Signing)?;
        let response = self
            .http
            .post(endpoint)
            .header(AUTHORIZATION, authorization)
            .header(CONTENT_ENCODING, "aes128gcm")
            .header(CONTENT_TYPE, "application/octet-stream")
            .header("TTL", TIME_TO_LIVE)
            // Wakes a sleeping phone: without it FCM waits until the phone
            // wakes up by itself. The push gateway does the same.
            .header("Urgency", "high")
            .body(body)
            .send()
            .await
            .map_err(|error| WebPushError::Http(error.without_url()))?;
        let outcome = outcome(response.status());
        if matches!(outcome, PushOutcome::Failed | PushOutcome::Rejected) {
            tracing::warn!(
                device = %message.device,
                status = %response.status(),
                "the push service refused a Web Push message"
            );
        }
        Ok(outcome)
    }
}

/// RFC 8030: 201 Created means accepted; 404 and 410 mean the
/// subscription is gone. The codes for a message or signature the service
/// does not take (RFC 8292 names 401 and 403) stay the same for the next
/// attempt.
fn outcome(status: StatusCode) -> PushOutcome {
    if status.is_success() {
        PushOutcome::Sent
    } else if status == StatusCode::NOT_FOUND || status == StatusCode::GONE {
        PushOutcome::Unreachable
    } else if matches!(
        status,
        StatusCode::BAD_REQUEST
            | StatusCode::UNAUTHORIZED
            | StatusCode::FORBIDDEN
            | StatusCode::PAYLOAD_TOO_LARGE
    ) {
        PushOutcome::Rejected
    } else {
        PushOutcome::Failed
    }
}

#[cfg(test)]
mod tests;
