//! Use case: notify members on their devices that someone else changed
//! an expense or payment they take part in (ADR 0008). A job
//! runs it every few seconds.

use std::collections::{BTreeSet, HashMap, HashSet};
use std::sync::Arc;

use domain::{Device, NotificationEvent, UserId};

use crate::ports::{
    ChangeFeed, DeviceRepository, PushMessage, PushOutcome, PushSender, RepositoryError,
};

pub struct SendNotifications {
    feed: Arc<dyn ChangeFeed>,
    devices: Arc<dyn DeviceRepository>,
    sender: Arc<dyn PushSender>,
}

/// What one round did.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct SentNotifications {
    pub sent: usize,
    pub failed: usize,
    /// Devices removed because their push service no longer reaches them.
    pub removed: usize,
}

impl SendNotifications {
    #[must_use]
    pub fn new(
        feed: Arc<dyn ChangeFeed>,
        devices: Arc<dyn DeviceRepository>,
        sender: Arc<dyn PushSender>,
    ) -> Self {
        Self {
            feed,
            devices,
            sender,
        }
    }

    /// Takes the changes since the last round and notifies every device
    /// of each change's recipients that wants it and that the server can
    /// reach. Messages that fail are not sent again.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails before anything is sent;
    /// if the changes were taken by then, their notifications are lost.
    /// A device that cannot be removed after sending is logged and tried
    /// again when its next message fails.
    pub async fn execute(&self) -> Result<SentNotifications, RepositoryError> {
        let changes = self.feed.take().await?;
        let recipients: Vec<Vec<UserId>> =
            changes.iter().map(NotificationEvent::recipients).collect();
        let users: BTreeSet<UserId> = recipients.iter().flatten().copied().collect();
        if users.is_empty() {
            return Ok(SentNotifications::default());
        }
        let users: Vec<UserId> = users.into_iter().collect();
        let mut devices: HashMap<UserId, Vec<Device>> = HashMap::new();
        for device in self.devices.list_for_users(&users).await? {
            if self.sender.reaches(device.address.transport()) {
                devices.entry(device.user).or_default().push(device);
            }
        }
        let mut messages = Vec::new();
        for (change, recipients) in changes.iter().zip(&recipients) {
            for device in recipients.iter().filter_map(|u| devices.get(u)).flatten() {
                if device.notifications.wants(&change.notification) {
                    messages.push(PushMessage {
                        device: device.id,
                        address: device.address.clone(),
                        notification: change.notification,
                    });
                }
            }
        }
        if messages.is_empty() {
            return Ok(SentNotifications::default());
        }
        let outcomes = self.sender.send(&messages).await;
        let mut sent = SentNotifications::default();
        let mut unreachable = HashSet::new();
        for (message, outcome) in messages.iter().zip(outcomes) {
            match outcome {
                PushOutcome::Sent => sent.sent += 1,
                PushOutcome::Failed => sent.failed += 1,
                PushOutcome::Unreachable => {
                    sent.failed += 1;
                    unreachable.insert((message.device, message.address.token()));
                }
            }
        }
        for (device, token) in unreachable {
            match self.devices.delete_unreachable(device, token).await {
                Ok(true) => sent.removed += 1,
                Ok(false) => {}
                Err(error) => {
                    tracing::warn!(error = ?error, %device, "cannot remove an unreachable device");
                }
            }
        }
        Ok(sent)
    }
}

#[cfg(test)]
mod tests;
