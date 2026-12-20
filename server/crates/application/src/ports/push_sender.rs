//! Port: delivering notifications to devices, through the push gateway or
//! by Web Push (ADR 0008).

use async_trait::async_trait;
use domain::{DeviceId, Notification, PushAddress, Transport};

/// A notification for one device.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PushMessage {
    pub device: DeviceId,
    pub address: PushAddress,
    pub notification: Notification,
}

/// What became of a message.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PushOutcome {
    Sent,
    /// The push service no longer knows the token or endpoint; the device
    /// will not get messages again until it registers anew.
    Unreachable,
    /// The message did not arrive, maybe for now; the sender logged why.
    Failed,
    /// The message did not arrive and would not the next time either, such
    /// as one the push service refuses; the sender logged why. The device
    /// stays, as a later message may fare better.
    Rejected,
}

#[async_trait]
pub trait PushSender: Send + Sync {
    /// Whether this server can deliver to devices of the transport. FCM
    /// and APNs need a push gateway.
    fn reaches(&self, transport: Transport) -> bool;

    /// Delivers the messages, each once, and says what became of each, in
    /// their order. It never retries.
    async fn send(&self, messages: &[PushMessage]) -> Vec<PushOutcome>;
}
