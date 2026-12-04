//! What a device receives, the same through the gateway and by Web Push:
//! the kind of event and IDs, all as strings, which FCM requires of its
//! data (ADR 0008).
//!
//! ```json
//! {"type": "expense_created", "groupId": "…", "expenseId": "…"}
//! {"type": "member_joined", "groupId": "…", "memberId": "<who joined>"}
//! {"type": "payment_reminder", "groupId": "…", "memberId": "<who asks>"}
//! ```

use domain::{ChangeKind, Notification, Subject};
use serde::Serialize;

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub(super) struct NotificationPayload {
    #[serde(rename = "type")]
    kind: &'static str,
    group_id: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    expense_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    payment_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    member_id: Option<String>,
}

impl From<&Notification> for NotificationPayload {
    fn from(notification: &Notification) -> Self {
        let (kind, expense_id, payment_id, member_id) = match notification.subject {
            Subject::Expense(id, kind) => (
                match kind {
                    ChangeKind::Created => "expense_created",
                    ChangeKind::Changed => "expense_changed",
                    ChangeKind::Deleted => "expense_deleted",
                },
                Some(id.as_uuid()),
                None,
                None,
            ),
            Subject::Payment(id, kind) => (
                match kind {
                    ChangeKind::Created => "payment_created",
                    ChangeKind::Changed => "payment_changed",
                    ChangeKind::Deleted => "payment_deleted",
                },
                None,
                Some(id.as_uuid()),
                None,
            ),
            Subject::MemberJoined(member) => ("member_joined", None, None, Some(member.as_uuid())),
            Subject::PaymentReminder(member) => {
                ("payment_reminder", None, None, Some(member.as_uuid()))
            }
        };
        Self {
            kind,
            group_id: notification.group.as_uuid().to_string(),
            expense_id: expense_id.map(|id| id.to_string()),
            payment_id: payment_id.map(|id| id.to_string()),
            member_id: member_id.map(|id| id.to_string()),
        }
    }
}

#[cfg(test)]
mod tests;
