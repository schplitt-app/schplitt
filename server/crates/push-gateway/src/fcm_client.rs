//! Sends to Android devices through FCM HTTP v1. A Google service
//! account signs a token (RS256) that Google exchanges for an access
//! token for an hour; each message is one request.
//!
//! Messages carry only data with high priority, so the app wakes up and
//! writes the notification in its own language.

use std::collections::BTreeMap;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use reqwest::StatusCode;
use serde::{Deserialize, Serialize};
use serde_json::json;
use tokio::sync::Mutex;

use crate::notification::Outcome;
use crate::signing_key::{KeyError, SigningKey};

const FCM_URL: &str = "https://fcm.googleapis.com";

const SCOPE: &str = "https://www.googleapis.com/auth/firebase.messaging";

/// How long FCM keeps a message for a device that is offline.
const TIME_TO_LIVE: &str = "86400s";

/// An access token is renewed this long before it expires.
const RENEW_BEFORE: Duration = Duration::from_secs(300);

/// After Google refused or did not answer, messages fail at once for
/// this long instead of each asking again.
const TOKEN_RETRY_AFTER: Duration = Duration::from_secs(30);

/// How long asking Google for an access token may take.
const TOKEN_TIMEOUT: Duration = Duration::from_secs(10);

pub struct FcmClient {
    http: reqwest::Client,
    account: ServiceAccount,
    key: SigningKey,
    send_url: String,
    token: Mutex<TokenState>,
}

#[derive(Default)]
enum TokenState {
    #[default]
    None,
    Valid(AccessToken),
    /// Asking failed; the next attempt waits until then.
    Failed {
        retry_at: Instant,
    },
}

/// The fields of a service account's JSON key file the gateway uses.
#[derive(Deserialize)]
struct ServiceAccount {
    project_id: String,
    private_key: String,
    client_email: String,
    token_uri: String,
}

struct AccessToken {
    value: String,
    renew_at: Instant,
}

#[derive(Debug, thiserror::Error)]
pub enum FcmConfigError {
    #[error("the service account file is not a Google service account key: {0}")]
    File(#[from] serde_json::Error),
    #[error("the service account's private key: {0}")]
    Key(#[from] KeyError),
}

#[derive(Debug, thiserror::Error)]
enum FcmError {
    #[error(transparent)]
    Http(reqwest::Error),
    #[error("cannot sign the token for Google")]
    Signing,
    #[error("Google answered {0} for an access token")]
    TokenStatus(StatusCode),
    #[error("Google refused an access token a moment ago")]
    TokenBackoff,
}

#[derive(Serialize)]
struct Assertion<'a> {
    iss: &'a str,
    scope: &'static str,
    aud: &'a str,
    iat: u64,
    exp: u64,
}

#[derive(Deserialize)]
struct TokenResponse {
    access_token: String,
    expires_in: u64,
}

#[derive(Deserialize)]
struct ErrorResponse {
    error: ErrorBody,
}

#[derive(Deserialize)]
struct ErrorBody {
    #[serde(default)]
    details: Vec<ErrorDetail>,
}

#[derive(Deserialize)]
struct ErrorDetail {
    #[serde(rename = "errorCode", default)]
    error_code: String,
}

impl FcmClient {
    /// `service_account` is the JSON key file of a service account of
    /// the app's Firebase project.
    ///
    /// # Errors
    ///
    /// [`FcmConfigError`] if it is not one.
    pub fn new(service_account: &str, http: reqwest::Client) -> Result<Self, FcmConfigError> {
        Self::with_url(service_account, http, FCM_URL)
    }

    /// As [`FcmClient::new`], sending to `fcm_url` instead of Google.
    ///
    /// # Errors
    ///
    /// As [`FcmClient::new`].
    pub fn with_url(
        service_account: &str,
        http: reqwest::Client,
        fcm_url: &str,
    ) -> Result<Self, FcmConfigError> {
        let account: ServiceAccount = serde_json::from_str(service_account)?;
        let key = SigningKey::rs256(&account.private_key)?;
        let send_url = format!(
            "{}/v1/projects/{}/messages:send",
            fcm_url.trim_end_matches('/'),
            account.project_id
        );
        Ok(Self {
            http,
            account,
            key,
            send_url,
            token: Mutex::new(TokenState::None),
        })
    }

    /// The Firebase project messages go to.
    #[must_use]
    pub fn project_id(&self) -> &str {
        &self.account.project_id
    }

    pub async fn send(&self, token: &str, data: &BTreeMap<String, String>) -> Outcome {
        match self.try_send(token, data).await {
            Ok(outcome) => outcome,
            Err(error) => {
                tracing::warn!(error = ?error, "cannot send an FCM message");
                Outcome::Failed
            }
        }
    }

    async fn try_send(
        &self,
        token: &str,
        data: &BTreeMap<String, String>,
    ) -> Result<Outcome, FcmError> {
        let access_token = self.access_token().await?;
        let message = json!({
            "message": {
                "token": token,
                "data": data,
                "android": {"priority": "HIGH", "ttl": TIME_TO_LIVE},
            }
        });
        let response = self
            .http
            .post(&self.send_url)
            .bearer_auth(&access_token)
            .json(&message)
            .send()
            .await
            .map_err(|error| FcmError::Http(error.without_url()))?;
        let status = response.status();
        if status.is_success() {
            return Ok(Outcome::Sent);
        }
        if status == StatusCode::UNAUTHORIZED {
            // Revoked or expired early: the next message gets a new one,
            // unless another message renewed it meanwhile.
            let mut state = self.token.lock().await;
            if matches!(&*state, TokenState::Valid(token) if token.value == access_token) {
                *state = TokenState::None;
            }
        }
        let body = response.bytes().await.unwrap_or_default();
        let outcome = outcome(&body);
        if outcome == Outcome::Failed {
            tracing::warn!(%status, "FCM refused a message");
        }
        Ok(outcome)
    }

    /// The access token, renewed if it expires soon. Messages sent at the
    /// same time wait for one renewal; after a failed one, they fail at
    /// once for a while.
    async fn access_token(&self) -> Result<String, FcmError> {
        let mut state = self.token.lock().await;
        match &*state {
            TokenState::Valid(token) if Instant::now() < token.renew_at => {
                return Ok(token.value.clone());
            }
            TokenState::Failed { retry_at } if Instant::now() < *retry_at => {
                return Err(FcmError::TokenBackoff);
            }
            _ => {}
        }
        let renewed = self.renew_token().await;
        *state = match &renewed {
            Ok(token) => TokenState::Valid(AccessToken {
                value: token.value.clone(),
                renew_at: token.renew_at,
            }),
            Err(_) => TokenState::Failed {
                retry_at: Instant::now() + TOKEN_RETRY_AFTER,
            },
        };
        renewed.map(|token| token.value)
    }

    async fn renew_token(&self) -> Result<AccessToken, FcmError> {
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_secs();
        let assertion = self
            .key
            .sign(
                None,
                &Assertion {
                    iss: &self.account.client_email,
                    scope: SCOPE,
                    aud: &self.account.token_uri,
                    iat: now,
                    exp: now + 3600,
                },
            )
            .map_err(|_| FcmError::Signing)?;
        let form = url::form_urlencoded::Serializer::new(String::new())
            .append_pair("grant_type", "urn:ietf:params:oauth:grant-type:jwt-bearer")
            .append_pair("assertion", &assertion)
            .finish();
        let response = self
            .http
            .post(&self.account.token_uri)
            .header(
                reqwest::header::CONTENT_TYPE,
                "application/x-www-form-urlencoded",
            )
            .body(form)
            .timeout(TOKEN_TIMEOUT)
            .send()
            .await
            .map_err(FcmError::Http)?;
        if !response.status().is_success() {
            return Err(FcmError::TokenStatus(response.status()));
        }
        let token: TokenResponse = response.json().await.map_err(FcmError::Http)?;
        let lifetime = Duration::from_secs(token.expires_in).saturating_sub(RENEW_BEFORE);
        Ok(AccessToken {
            value: token.access_token,
            renew_at: Instant::now() + lifetime,
        })
    }
}

/// FCM answers `UNREGISTERED` (404) for tokens of uninstalled apps and
/// `SENDER_ID_MISMATCH` (403) for tokens of another Firebase project, such
/// as an app someone built themselves. Every other error, even a 404
/// without these codes (say, for a wrong project), may be the gateway's
/// fault and deletes nothing.
fn outcome(body: &[u8]) -> Outcome {
    let gone = serde_json::from_slice::<ErrorResponse>(body).is_ok_and(|error| {
        error.error.details.iter().any(|detail| {
            matches!(
                detail.error_code.as_str(),
                "UNREGISTERED" | "SENDER_ID_MISMATCH"
            )
        })
    });
    if gone {
        Outcome::Unreachable
    } else {
        Outcome::Failed
    }
}

#[cfg(test)]
mod tests;
