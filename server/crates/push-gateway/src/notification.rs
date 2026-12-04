//! The gateway's protocol (ADR 0008): a Schplitt server posts up to 100
//! notifications, each a transport, a device token and string data, and
//! gets one result per notification, in their order.

use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

/// The most notifications one request may carry.
pub const MAX_NOTIFICATIONS: usize = 100;

/// The longest token the gateway takes, as the server does.
pub const MAX_TOKEN_CHARS: usize = 2048;

/// The most bytes of data a notification may carry, keys and values
/// together; FCM allows 4 KB for the whole message.
pub const MAX_DATA_BYTES: usize = 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Transport {
    Fcm,
    Apns,
    ApnsSandbox,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Notification {
    pub transport: Transport,
    pub token: String,
    /// What the app gets, such as `type` and `groupId`; strings only, as
    /// FCM requires.
    pub data: BTreeMap<String, String>,
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct NotificationRequest {
    pub notifications: Vec<Notification>,
}

/// What became of a notification.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(tag = "status", rename_all = "snake_case")]
pub enum Outcome {
    Sent,
    /// The push service no longer knows the token; the server deletes the
    /// device.
    Unreachable,
    /// Not delivered, maybe for now; the server does not retry.
    Failed,
    /// Over the sender's limit; servers count it as failed.
    RateLimited,
}

#[derive(Debug, Serialize)]
pub struct NotificationResponse {
    pub results: Vec<Outcome>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum InvalidRequest {
    #[error("a request carries 1 to {MAX_NOTIFICATIONS} notifications")]
    Count,
    #[error("notification {0} has no valid token")]
    Token(usize),
    #[error("notification {0} carries more than {MAX_DATA_BYTES} bytes of data")]
    Data(usize),
}

impl NotificationRequest {
    /// Checks what the push services would refuse anyway, before any
    /// notification counts toward the sender's limit.
    ///
    /// # Errors
    ///
    /// [`InvalidRequest`] for the first problem found.
    pub fn validate(&self) -> Result<(), InvalidRequest> {
        if self.notifications.is_empty() || self.notifications.len() > MAX_NOTIFICATIONS {
            return Err(InvalidRequest::Count);
        }
        for (index, notification) in self.notifications.iter().enumerate() {
            if !notification.has_valid_token() {
                return Err(InvalidRequest::Token(index));
            }
            let bytes: usize = notification
                .data
                .iter()
                .map(|(key, value)| key.len() + value.len())
                .sum();
            if bytes > MAX_DATA_BYTES {
                return Err(InvalidRequest::Data(index));
            }
        }
        Ok(())
    }
}

impl Notification {
    /// Printable ASCII of up to [`MAX_TOKEN_CHARS`]; APNs tokens are
    /// hexadecimal.
    fn has_valid_token(&self) -> bool {
        let token = &self.token;
        let printable = !token.is_empty()
            && token.len() <= MAX_TOKEN_CHARS
            && token.bytes().all(|b| b.is_ascii_graphic());
        match self.transport {
            Transport::Fcm => printable,
            Transport::Apns | Transport::ApnsSandbox => {
                printable && token.bytes().all(|b| b.is_ascii_hexdigit())
            }
        }
    }
}

#[cfg(test)]
mod tests;
