//! Use case: ask members to pay what the settlement says they owe
//! (ADR 0008). The notification job sends the reminders.

use std::sync::Arc;

use chrono::TimeDelta;
use domain::{GroupId, REMINDER_INTERVAL_HOURS, ReminderTarget, UserId, members_to_remind};

use crate::policies::GroupAccess;
use crate::ports::{BalanceRepository, GroupRepository, ReminderRepository, SentReminder};
use crate::use_cases::GroupError;

pub struct RemindToPay {
    groups: Arc<dyn GroupRepository>,
    balances: Arc<dyn BalanceRepository>,
    reminders: Arc<dyn ReminderRepository>,
}

/// How long a member waits before reminding the same person again.
pub(crate) fn reminder_interval() -> TimeDelta {
    TimeDelta::hours(i64::from(REMINDER_INTERVAL_HOURS))
}

impl RemindToPay {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        balances: Arc<dyn BalanceRepository>,
        reminders: Arc<dyn ReminderRepository>,
    ) -> Self {
        Self {
            groups,
            balances,
            reminders,
        }
    }

    /// Reminds one member who pays the user in the settlement, or every
    /// member who pays in it. Members the user reminded in the last 24
    /// hours are left out.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::NotRemindable`] if the one member is a
    /// placeholder, the user or not in the group,
    /// [`GroupError::NothingOwed`] if nobody of them pays,
    /// [`GroupError::RemindedRecently`] if the user reminded all of them
    /// recently, [`GroupError::Storage`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        target: ReminderTarget,
    ) -> Result<Vec<SentReminder>, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let sender = access.me().id;
        let balances = self
            .balances
            .balances(group)
            .await?
            .ok_or(GroupError::NotFound)?;
        let members = members_to_remind(sender, target, &balances.transfers(), &current.members)?;
        let recorded = self
            .reminders
            .record(group, sender, &members, reminder_interval())
            .await?;
        match recorded.wait {
            Some(wait) if recorded.recorded.is_empty() => Err(GroupError::RemindedRecently(wait)),
            _ => Ok(recorded.recorded),
        }
    }
}

#[cfg(test)]
mod tests;
