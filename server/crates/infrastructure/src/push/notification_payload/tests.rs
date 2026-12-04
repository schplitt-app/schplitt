use domain::{ExpenseId, GroupId, MemberId, PaymentId};
use serde_json::json;

use super::*;

const GROUP: &str = "0195f2a0-0000-7000-8000-000000000001";
const ENTRY: &str = "0195f2a0-0000-7000-8000-000000000002";

fn payload(subject: Subject) -> serde_json::Value {
    let notification = Notification {
        group: GroupId::from_uuid(GROUP.parse().unwrap()),
        subject,
    };
    serde_json::to_value(NotificationPayload::from(&notification)).unwrap()
}

#[test]
fn expenses_name_the_group_and_the_expense() {
    let expense = ExpenseId::from_uuid(ENTRY.parse().unwrap());
    for (kind, name) in [
        (ChangeKind::Created, "expense_created"),
        (ChangeKind::Changed, "expense_changed"),
        (ChangeKind::Deleted, "expense_deleted"),
    ] {
        assert_eq!(
            payload(Subject::Expense(expense, kind)),
            json!({"type": name, "groupId": GROUP, "expenseId": ENTRY})
        );
    }
}

#[test]
fn payments_name_the_group_and_the_payment() {
    let payment = PaymentId::from_uuid(ENTRY.parse().unwrap());
    for (kind, name) in [
        (ChangeKind::Created, "payment_created"),
        (ChangeKind::Changed, "payment_changed"),
        (ChangeKind::Deleted, "payment_deleted"),
    ] {
        assert_eq!(
            payload(Subject::Payment(payment, kind)),
            json!({"type": name, "groupId": GROUP, "paymentId": ENTRY})
        );
    }
}

#[test]
fn joins_and_reminders_name_the_group_and_the_member() {
    let member = MemberId::from_uuid(ENTRY.parse().unwrap());
    assert_eq!(
        payload(Subject::MemberJoined(member)),
        json!({"type": "member_joined", "groupId": GROUP, "memberId": ENTRY})
    );
    assert_eq!(
        payload(Subject::PaymentReminder(member)),
        json!({"type": "payment_reminder", "groupId": GROUP, "memberId": ENTRY})
    );
}
