//! Notifications: what members hear when someone else changes an expense
//! or payment they take part in, joins their group or reminds them to pay
//! (ADR 0008). A notification names only the kind of
//! event and IDs; the app loads the details.

use crate::device::NotificationSettings;
use crate::expense::ExpenseId;
use crate::group::GroupId;
use crate::member::MemberId;
use crate::payment::PaymentId;
use crate::user::UserId;

/// Devices not registered for this many days are deleted. Google lets
/// FCM tokens of apps that have not run for 270 days expire, so a device
/// seen more recently may still be reachable.
pub const DEVICE_RETENTION_DAYS: u32 = 270;

/// What happened to the entry.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum ChangeKind {
    Created,
    Changed,
    Deleted,
}

/// What the notification is about.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Subject {
    Expense(ExpenseId, ChangeKind),
    Payment(PaymentId, ChangeKind),
    /// The member joined the group through an invite.
    MemberJoined(MemberId),
    /// The member asks the recipient to pay what they owe.
    PaymentReminder(MemberId),
}

/// What a device is told.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Notification {
    pub group: GroupId,
    pub subject: Subject,
}

impl NotificationSettings {
    /// Whether a device with these settings wants the notification.
    #[must_use]
    pub const fn wants(&self, notification: &Notification) -> bool {
        match notification.subject {
            Subject::Expense(_, ChangeKind::Created) => self.new_expenses,
            Subject::Expense(_, ChangeKind::Changed | ChangeKind::Deleted) => self.changed_expenses,
            Subject::Payment(..) => self.payments,
            Subject::MemberJoined(_) => self.new_members,
            Subject::PaymentReminder(_) => self.payment_reminders,
        }
    }
}

/// Something in a group that members may be notified about.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NotificationEvent {
    pub notification: Notification,
    /// Who caused it: who changed the entry, joined or sent the reminder;
    /// `None` if no user did, or they were deleted.
    pub actor: Option<UserId>,
    /// The users it concerns, as the group is now: for an entry the
    /// members it names (the payers and everyone with a share, or the
    /// sender and the receiver; for a changed expense also those it
    /// named before), for a join every member, for a reminder
    /// the member reminded. Members who left or were removed,
    /// placeholders and members who muted the group are not among them.
    /// May hold a user twice.
    pub participants: Vec<UserId>,
}

impl NotificationEvent {
    /// The users to notify: every participant except whoever caused the
    /// event, each once, in ascending order.
    #[must_use]
    pub fn recipients(&self) -> Vec<UserId> {
        let mut recipients: Vec<UserId> = self
            .participants
            .iter()
            .copied()
            .filter(|user| Some(*user) != self.actor)
            .collect();
        recipients.sort_unstable();
        recipients.dedup();
        recipients
    }
}

#[cfg(test)]
mod tests;
