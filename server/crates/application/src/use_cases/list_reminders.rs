//! Use case: the reminders the user sent in a group within the last 24
//! hours, so clients show when they may remind someone again (ADR 0008).

use std::sync::Arc;

use domain::{GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, ReminderRepository, SentReminder};
use crate::use_cases::GroupError;
use crate::use_cases::remind_to_pay::reminder_interval;

pub struct ListReminders {
    groups: Arc<dyn GroupRepository>,
    reminders: Arc<dyn ReminderRepository>,
}

impl ListReminders {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, reminders: Arc<dyn ReminderRepository>) -> Self {
        Self { groups, reminders }
    }

    /// The latest reminder per member, ordered by member.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
    ) -> Result<Vec<SentReminder>, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self
            .reminders
            .sent_within(group, access.me().id, reminder_interval())
            .await?)
    }
}
