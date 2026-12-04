//! Sends each notification to the push service of its transport, several
//! at once.

use futures_util::{StreamExt, stream};
use tokio::time::Instant;

use crate::apns_client::ApnsClient;
use crate::fcm_client::FcmClient;
use crate::notification::{Notification, Outcome, Transport};

/// How many messages are under way at once. FCM and APNs multiplex them
/// over one HTTP/2 connection each.
const CONCURRENCY: usize = 32;

pub struct PushDispatcher {
    fcm: Option<FcmClient>,
    apns: Option<ApnsClient>,
}

impl PushDispatcher {
    /// Transports without a client get `failed`.
    #[must_use]
    pub fn new(fcm: Option<FcmClient>, apns: Option<ApnsClient>) -> Self {
        Self { fcm, apns }
    }

    /// Whether the gateway has credentials for the transport.
    #[must_use]
    pub const fn reaches(&self, transport: Transport) -> bool {
        match transport {
            Transport::Fcm => self.fcm.is_some(),
            Transport::Apns | Transport::ApnsSandbox => self.apns.is_some(),
        }
    }

    /// Sends the notifications; the outcomes keep their order. What is
    /// not sent by `deadline` fails, so the server gets an answer before
    /// it gives up waiting.
    pub async fn send(&self, notifications: &[&Notification], deadline: Instant) -> Vec<Outcome> {
        // Unordered, so one slow message holds up no others; the indices
        // restore the order.
        let sends: Vec<_> = notifications
            .iter()
            .enumerate()
            .map(|(index, notification)| async move {
                let outcome = tokio::time::timeout_at(deadline, self.send_one(notification))
                    .await
                    .unwrap_or(Outcome::Failed);
                (index, outcome)
            })
            .collect();
        let mut outcomes: Vec<(usize, Outcome)> = stream::iter(sends)
            .buffer_unordered(CONCURRENCY)
            .collect()
            .await;
        outcomes.sort_unstable_by_key(|(index, _)| *index);
        outcomes.into_iter().map(|(_, outcome)| outcome).collect()
    }

    async fn send_one(&self, notification: &Notification) -> Outcome {
        let token = notification.token.as_str();
        let data = &notification.data;
        match (notification.transport, &self.fcm, &self.apns) {
            (Transport::Fcm, Some(fcm), _) => fcm.send(token, data).await,
            (Transport::Apns, _, Some(apns)) => apns.send(false, token, data).await,
            (Transport::ApnsSandbox, _, Some(apns)) => apns.send(true, token, data).await,
            _ => Outcome::Failed,
        }
    }
}
