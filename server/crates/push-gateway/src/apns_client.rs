//! Sends to iOS devices through APNs over HTTP/2 with token
//! authentication: the operator's `.p8` key signs a provider token
//! (ES256) that is renewed every 40 minutes.
//!
//! iOS shows only notifications with text, and data-only messages arrive
//! unreliably, so each message is an alert whose text the app supplies:
//! `loc-key` names a string in the app's own translations, such as
//! `push.expense_created`. `mutable-content` lets a notification service
//! extension of the app load the details and replace the text. Messages
//! of one group share a thread.

use std::collections::BTreeMap;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use reqwest::StatusCode;
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value, json};
use tokio::sync::Mutex;

use crate::notification::Outcome;
use crate::signing_key::{KeyError, SigningKey};

const PRODUCTION_URL: &str = "https://api.push.apple.com";
const SANDBOX_URL: &str = "https://api.sandbox.push.apple.com";

/// Apple accepts a provider token for an hour and refuses new ones more
/// often than every 20 minutes.
const TOKEN_LIFETIME: Duration = Duration::from_mins(40);
const TOKEN_MIN_AGE: Duration = Duration::from_mins(20);

/// How long APNs keeps a message for a device that is offline.
const TIME_TO_LIVE: Duration = Duration::from_hours(24);

/// Where an app's notifications go and who signs them.
#[derive(Debug, Clone)]
pub struct ApnsConfig {
    /// The `.p8` key from the Apple developer account.
    pub key_pem: String,
    /// The key's ID, ten characters.
    pub key_id: String,
    /// The developer account's team ID.
    pub team_id: String,
    /// The app's bundle ID, such as `de.schepel.schplitt`.
    pub topic: String,
}

pub struct ApnsClient {
    http: reqwest::Client,
    key: SigningKey,
    key_id: String,
    team_id: String,
    topic: String,
    production_url: String,
    sandbox_url: String,
    token: Mutex<Option<ProviderToken>>,
}

struct ProviderToken {
    value: String,
    issued_at: Instant,
}

#[derive(Debug, thiserror::Error)]
enum ApnsError {
    #[error(transparent)]
    Http(reqwest::Error),
    #[error("cannot sign the provider token")]
    Signing,
}

#[derive(Serialize)]
struct Claims<'a> {
    iss: &'a str,
    iat: u64,
}

#[derive(Deserialize)]
struct ErrorResponse {
    #[serde(default)]
    reason: String,
}

impl ApnsClient {
    /// `http` must speak HTTP/2, which APNs requires.
    ///
    /// # Errors
    ///
    /// [`KeyError`] if the key is not a `.p8` key.
    pub fn new(config: ApnsConfig, http: reqwest::Client) -> Result<Self, KeyError> {
        Self::with_urls(config, http, PRODUCTION_URL, SANDBOX_URL)
    }

    /// As [`ApnsClient::new`], sending to other servers than Apple's.
    ///
    /// # Errors
    ///
    /// As [`ApnsClient::new`].
    pub fn with_urls(
        config: ApnsConfig,
        http: reqwest::Client,
        production_url: &str,
        sandbox_url: &str,
    ) -> Result<Self, KeyError> {
        Ok(Self {
            http,
            key: SigningKey::es256(&config.key_pem)?,
            key_id: config.key_id,
            team_id: config.team_id,
            topic: config.topic,
            production_url: production_url.trim_end_matches('/').to_owned(),
            sandbox_url: sandbox_url.trim_end_matches('/').to_owned(),
            token: Mutex::new(None),
        })
    }

    /// The app's bundle ID.
    #[must_use]
    pub fn topic(&self) -> &str {
        &self.topic
    }

    /// `sandbox` for development builds of the app.
    pub async fn send(
        &self,
        sandbox: bool,
        token: &str,
        data: &BTreeMap<String, String>,
    ) -> Outcome {
        match self.try_send(sandbox, token, data).await {
            Ok(outcome) => outcome,
            Err(error) => {
                tracing::warn!(error = ?error, sandbox, "cannot send an APNs message");
                Outcome::Failed
            }
        }
    }

    async fn try_send(
        &self,
        sandbox: bool,
        token: &str,
        data: &BTreeMap<String, String>,
    ) -> Result<Outcome, ApnsError> {
        let provider_token = self.provider_token().await?;
        let base = if sandbox {
            &self.sandbox_url
        } else {
            &self.production_url
        };
        let expiration = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .saturating_add(TIME_TO_LIVE)
            .as_secs();
        let response = self
            .http
            .post(format!("{base}/3/device/{token}"))
            .bearer_auth(&provider_token)
            .header("apns-topic", &self.topic)
            .header("apns-push-type", "alert")
            .header("apns-priority", "10")
            .header("apns-expiration", expiration.to_string())
            .json(&payload(data))
            .send()
            .await
            .map_err(|error| ApnsError::Http(error.without_url()))?;
        let status = response.status();
        if status.is_success() {
            return Ok(Outcome::Sent);
        }
        let reason = response
            .json::<ErrorResponse>()
            .await
            .map_or_default(|error| error.reason);
        if matches!(
            reason.as_str(),
            "ExpiredProviderToken" | "InvalidProviderToken"
        ) {
            self.discard_token(&provider_token).await;
        }
        let outcome = outcome(status, &reason);
        if outcome == Outcome::Failed {
            tracing::warn!(%status, %reason, sandbox, "APNs refused a message");
        }
        Ok(outcome)
    }

    /// Renews the token Apple refused, unless another message renewed it
    /// meanwhile or it is too young: Apple refuses tokens renewed more
    /// often than every 20 minutes, and a wrong key ID or team ID would
    /// not get better anyway.
    async fn discard_token(&self, refused: &str) {
        let mut cached = self.token.lock().await;
        if cached.as_ref().is_some_and(|token| {
            token.value == refused && token.issued_at.elapsed() >= TOKEN_MIN_AGE
        }) {
            *cached = None;
        }
    }

    /// The provider token, renewed when it is 40 minutes old.
    async fn provider_token(&self) -> Result<String, ApnsError> {
        let mut cached = self.token.lock().await;
        if let Some(token) = cached
            .as_ref()
            .filter(|token| token.issued_at.elapsed() < TOKEN_LIFETIME)
        {
            return Ok(token.value.clone());
        }
        let iat = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_secs();
        let value = self
            .key
            .sign(
                Some(&self.key_id),
                &Claims {
                    iss: &self.team_id,
                    iat,
                },
            )
            .map_err(|_| ApnsError::Signing)?;
        *cached = Some(ProviderToken {
            value: value.clone(),
            issued_at: Instant::now(),
        });
        Ok(value)
    }
}

/// The alert with the data next to `aps`, where the app reads it.
fn payload(data: &BTreeMap<String, String>) -> Value {
    let loc_key = data
        .get("type")
        .map_or_else(|| "push.update".to_owned(), |kind| format!("push.{kind}"));
    let mut aps = json!({
        "alert": {"loc-key": loc_key},
        "mutable-content": 1,
        "sound": "default",
    });
    if let Some(group) = data.get("groupId") {
        aps["thread-id"] = Value::String(group.clone());
    }
    let mut payload: Map<String, Value> = data
        .iter()
        .filter(|(key, _)| key.as_str() != "aps")
        .map(|(key, value)| (key.clone(), Value::String(value.clone())))
        .collect();
    payload.insert("aps".to_owned(), aps);
    Value::Object(payload)
}

/// 410 means the app was removed; `BadDeviceToken` and
/// `DeviceTokenNotForTopic` mean the token belongs to another
/// environment or app.
fn outcome(status: StatusCode, reason: &str) -> Outcome {
    if status == StatusCode::GONE
        || matches!(
            reason,
            "BadDeviceToken" | "DeviceTokenNotForTopic" | "Unregistered"
        )
    {
        Outcome::Unreachable
    } else {
        Outcome::Failed
    }
}

#[cfg(test)]
mod tests;
