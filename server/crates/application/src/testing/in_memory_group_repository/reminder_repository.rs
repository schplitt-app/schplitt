//! The payment reminders of [`InMemoryGroupRepository`]. Their clock
//! starts at [`NOW`]; tests move it with
//! [`InMemoryGroupRepository::advance_clock`].

use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use domain::{GroupId, MemberId};

use super::InMemoryGroupRepository;
use super::invite_repository::NOW;
use crate::ports::{RecordedReminders, ReminderRepository, RepositoryError, SentReminder};

pub(super) struct StoredReminder {
    group: GroupId,
    sender: MemberId,
    member: MemberId,
    sent_at: DateTime<Utc>,
}

impl InMemoryGroupRepository {
    /// Moves the clock of reminders forward.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn advance_clock(&self, by: TimeDelta) {
        self.state.lock().unwrap().elapsed += by;
    }

    /// Every reminder recorded, as (group, sender, member reminded).
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn reminders(&self) -> Vec<(GroupId, MemberId, MemberId)> {
        let state = self.state.lock().unwrap();
        state
            .reminders
            .iter()
            .map(|reminder| (reminder.group, reminder.sender, reminder.member))
            .collect()
    }
}

/// The latest reminder per member that `sender` sent in `group` since
/// `since`, ordered by member.
fn latest(
    reminders: &[StoredReminder],
    group: GroupId,
    sender: MemberId,
    since: DateTime<Utc>,
) -> Vec<SentReminder> {
    let mut sent: Vec<SentReminder> = Vec::new();
    for reminder in reminders
        .iter()
        .filter(|r| r.group == group && r.sender == sender && r.sent_at > since)
    {
        match sent.iter_mut().find(|s| s.member == reminder.member) {
            Some(existing) => existing.sent_at = existing.sent_at.max(reminder.sent_at),
            None => sent.push(SentReminder {
                member: reminder.member,
                sent_at: reminder.sent_at,
            }),
        }
    }
    sent.sort_by_key(|reminder| reminder.member);
    sent
}

#[async_trait]
impl ReminderRepository for InMemoryGroupRepository {
    async fn record(
        &self,
        group: GroupId,
        sender: MemberId,
        members: &[MemberId],
        interval: TimeDelta,
    ) -> Result<RecordedReminders, RepositoryError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let now = NOW + state.elapsed;
        let recent = latest(&state.reminders, group, sender, now - interval);
        let mut members = members.to_vec();
        members.sort_unstable();
        members.dedup();
        let mut recorded = Vec::new();
        let mut wait: Option<TimeDelta> = None;
        for member in members {
            if let Some(last) = recent.iter().find(|r| r.member == member) {
                let left = last.sent_at + interval - now;
                wait = Some(wait.map_or(left, |wait| wait.min(left)));
                continue;
            }
            state.reminders.push(StoredReminder {
                group,
                sender,
                member,
                sent_at: now,
            });
            recorded.push(SentReminder {
                member,
                sent_at: now,
            });
        }
        Ok(RecordedReminders { recorded, wait })
    }

    async fn sent_within(
        &self,
        group: GroupId,
        sender: MemberId,
        interval: TimeDelta,
    ) -> Result<Vec<SentReminder>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let now = NOW + state.elapsed;
        Ok(latest(&state.reminders, group, sender, now - interval))
    }
}
