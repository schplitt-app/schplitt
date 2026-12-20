//! Use case: notify members on their devices that someone else changed
//! an expense or payment they take part in (ADR 0008). A job
//! runs it every few seconds.

use std::collections::{BTreeSet, HashMap, HashSet};
use std::sync::{Arc, Mutex, PoisonError};

use domain::{Device, NotificationEvent, UserId};

use crate::ports::{
    ChangeFeed, DeviceRepository, PushMessage, PushOutcome, PushSender, RepositoryError,
};

/// A message that failed waits this many rounds before each further
/// attempt: with a round every five seconds, about 15 seconds, one minute
/// and four minutes. Then it is dropped; by then it is no news any more.
const RETRY_AFTER_ROUNDS: [u64; 3] = [3, 12, 48];

pub struct SendNotifications {
    feed: Arc<dyn ChangeFeed>,
    devices: Arc<dyn DeviceRepository>,
    sender: Arc<dyn PushSender>,
    /// Messages that failed and wait for another attempt. Kept in memory
    /// only: a restart loses them, like the rounds it misses.
    outbox: Mutex<Outbox>,
}

#[derive(Default)]
struct Outbox {
    round: u64,
    waiting: Vec<Retry>,
}

struct Retry {
    /// Whose device it is.
    user: UserId,
    message: PushMessage,
    /// Attempts made so far.
    attempts: usize,
    due: u64,
}

/// What one round did.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct SentNotifications {
    pub sent: usize,
    pub failed: usize,
    /// Messages that failed and will be tried again in a later round.
    pub retrying: usize,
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
            outbox: Mutex::default(),
        }
    }

    /// Counts the round and takes the messages due for another attempt.
    fn due_retries(&self) -> Vec<Retry> {
        let mut outbox = self.outbox.lock().unwrap_or_else(PoisonError::into_inner);
        outbox.round += 1;
        let round = outbox.round;
        let (due, waiting) = std::mem::take(&mut outbox.waiting)
            .into_iter()
            .partition(|retry| retry.due <= round);
        outbox.waiting = waiting;
        due
    }

    /// Keeps a failed message for another attempt, unless it had all of
    /// them; says whether it does.
    fn retry_later(&self, user: UserId, message: PushMessage, attempts: usize) -> bool {
        let Some(wait) = RETRY_AFTER_ROUNDS.get(attempts - 1) else {
            return false;
        };
        let mut outbox = self.outbox.lock().unwrap_or_else(PoisonError::into_inner);
        let due = outbox.round + wait;
        outbox.waiting.push(Retry {
            user,
            message,
            attempts,
            due,
        });
        true
    }

    /// Takes the changes since the last round and notifies every device
    /// of each change's recipients that wants it and that the server can
    /// reach. A message that fails is tried up to three more times in
    /// later rounds, while its device is still registered with the same
    /// address and still wants it; one that was rejected is not. A failure may come after the push
    /// service took the message (a timeout), so it can arrive twice; the
    /// app shows it once.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails before anything is sent;
    /// if the changes were taken by then, their notifications are lost.
    /// Messages due for another attempt then wait for the next round.
    /// A device that cannot be removed after sending is logged and tried
    /// again when its next message fails.
    pub async fn execute(&self) -> Result<SentNotifications, RepositoryError> {
        let retries = self.due_retries();
        let ready = async {
            Ok((
                self.still_wanted(&retries).await?,
                self.fresh_messages().await?,
            ))
        };
        let (wanted, fresh) = match ready.await {
            Ok(ready) => ready,
            Err(error) => {
                let mut outbox = self.outbox.lock().unwrap_or_else(PoisonError::into_inner);
                let round = outbox.round;
                outbox
                    .waiting
                    .extend(retries.into_iter().map(|retry| Retry {
                        due: round + 1,
                        ..retry
                    }));
                return Err(error);
            }
        };
        let retries: Vec<Retry> = retries
            .into_iter()
            .zip(wanted)
            .filter_map(|(retry, wanted)| wanted.then_some(retry))
            .collect();
        let attempts: Vec<usize> = retries
            .iter()
            .map(|retry| retry.attempts + 1)
            .chain(std::iter::repeat_n(1, fresh.len()))
            .collect();
        let (users, messages): (Vec<UserId>, Vec<PushMessage>) = retries
            .into_iter()
            .map(|retry| (retry.user, retry.message))
            .chain(fresh)
            .unzip();
        if messages.is_empty() {
            return Ok(SentNotifications::default());
        }
        let outcomes = self.sender.send(&messages).await;
        let mut sent = SentNotifications::default();
        let mut unreachable = HashSet::new();
        for (((message, outcome), attempts), user) in
            messages.into_iter().zip(outcomes).zip(attempts).zip(users)
        {
            match outcome {
                PushOutcome::Sent => sent.sent += 1,
                PushOutcome::Failed => {
                    sent.failed += 1;
                    if self.retry_later(user, message, attempts) {
                        sent.retrying += 1;
                    }
                }
                PushOutcome::Rejected => sent.failed += 1,
                PushOutcome::Unreachable => {
                    sent.failed += 1;
                    unreachable.insert((message.device, message.address.token().to_owned()));
                }
            }
        }
        for (device, token) in unreachable {
            match self.devices.delete_unreachable(device, &token).await {
                Ok(true) => sent.removed += 1,
                Ok(false) => {}
                Err(error) => {
                    tracing::warn!(error = ?error, %device, "cannot remove an unreachable device");
                }
            }
        }
        Ok(sent)
    }

    /// For each retry, whether its device is still registered with the
    /// same address and still wants the notification.
    async fn still_wanted(&self, retries: &[Retry]) -> Result<Vec<bool>, RepositoryError> {
        if retries.is_empty() {
            return Ok(Vec::new());
        }
        let users: Vec<UserId> = retries
            .iter()
            .map(|retry| retry.user)
            .collect::<BTreeSet<_>>()
            .into_iter()
            .collect();
        let devices = self.devices.list_for_users(&users).await?;
        Ok(retries
            .iter()
            .map(|retry| {
                devices.iter().any(|device| {
                    device.id == retry.message.device
                        && device.user == retry.user
                        && device.address == retry.message.address
                        && device.notifications.wants(&retry.message.notification)
                })
            })
            .collect())
    }

    /// The messages for the changes since the last round, with the users
    /// whose devices they go to.
    async fn fresh_messages(&self) -> Result<Vec<(UserId, PushMessage)>, RepositoryError> {
        let changes = self.feed.take().await?;
        let recipients: Vec<Vec<UserId>> =
            changes.iter().map(NotificationEvent::recipients).collect();
        let users: BTreeSet<UserId> = recipients.iter().flatten().copied().collect();
        if users.is_empty() {
            return Ok(Vec::new());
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
                    messages.push((
                        device.user,
                        PushMessage {
                            device: device.id,
                            address: device.address.clone(),
                            notification: change.notification,
                        },
                    ));
                }
            }
        }
        Ok(messages)
    }
}

#[cfg(test)]
mod tests;
