//! Port: the payment reminders members sent (ADR 0008).

use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use domain::{GroupId, MemberId};

use crate::ports::RepositoryError;

/// A reminder a member sent.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SentReminder {
    /// The member reminded.
    pub member: MemberId,
    pub sent_at: DateTime<Utc>,
}

/// What [`ReminderRepository::record`] did.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RecordedReminders {
    /// The reminders recorded, ordered by member.
    pub recorded: Vec<SentReminder>,
    /// How long until the first member left out because they were
    /// reminded recently can be reminded again; `None` if nobody was.
    pub wait: Option<TimeDelta>,
}

#[async_trait]
pub trait ReminderRepository: Send + Sync {
    /// Records a reminder from `sender` to each of `members` that the
    /// sender has not reminded in the group within the last `interval`.
    /// Two calls for the same sender take turns, so a member is never
    /// reminded twice within the interval.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails; then nothing is recorded.
    async fn record(
        &self,
        group: GroupId,
        sender: MemberId,
        members: &[MemberId],
        interval: TimeDelta,
    ) -> Result<RecordedReminders, RepositoryError>;

    /// The sender's reminders in the group within the last `interval`,
    /// the latest per member, ordered by member.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn sent_within(
        &self,
        group: GroupId,
        sender: MemberId,
        interval: TimeDelta,
    ) -> Result<Vec<SentReminder>, RepositoryError>;
}
