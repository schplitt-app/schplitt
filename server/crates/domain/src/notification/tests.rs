use uuid::Uuid;

use super::*;

fn user(n: u128) -> UserId {
    UserId::from_uuid(Uuid::from_u128(n))
}

fn notification(subject: Subject) -> Notification {
    Notification {
        group: GroupId::from_uuid(Uuid::from_u128(100)),
        subject,
    }
}

fn expense(kind: ChangeKind) -> Notification {
    notification(Subject::Expense(
        ExpenseId::from_uuid(Uuid::from_u128(200)),
        kind,
    ))
}

fn payment(kind: ChangeKind) -> Notification {
    notification(Subject::Payment(
        PaymentId::from_uuid(Uuid::from_u128(300)),
        kind,
    ))
}

fn joined() -> Notification {
    notification(Subject::MemberJoined(MemberId::from_uuid(Uuid::from_u128(
        400,
    ))))
}

fn reminder() -> Notification {
    notification(Subject::PaymentReminder(MemberId::from_uuid(
        Uuid::from_u128(500),
    )))
}

const KINDS: [ChangeKind; 3] = [
    ChangeKind::Created,
    ChangeKind::Changed,
    ChangeKind::Deleted,
];

const NOTHING: NotificationSettings = NotificationSettings {
    new_expenses: false,
    changed_expenses: false,
    payments: false,
    new_members: false,
    payment_reminders: false,
};

/// Every notification, for checking that a setting wants no others.
fn all() -> Vec<Notification> {
    let mut all: Vec<Notification> = KINDS.iter().map(|&kind| expense(kind)).collect();
    all.extend(KINDS.iter().map(|&kind| payment(kind)));
    all.extend([joined(), reminder()]);
    all
}

fn wanted(settings: NotificationSettings) -> Vec<Notification> {
    all()
        .into_iter()
        .filter(|notification| settings.wants(notification))
        .collect()
}

#[test]
fn new_expenses_have_their_own_setting() {
    let settings = NotificationSettings {
        new_expenses: true,
        ..NOTHING
    };
    assert_eq!(wanted(settings), [expense(ChangeKind::Created)]);
}

#[test]
fn changed_and_deleted_expenses_share_a_setting() {
    let settings = NotificationSettings {
        changed_expenses: true,
        ..NOTHING
    };
    assert_eq!(
        wanted(settings),
        [expense(ChangeKind::Changed), expense(ChangeKind::Deleted)]
    );
}

#[test]
fn every_change_of_a_payment_has_one_setting() {
    let settings = NotificationSettings {
        payments: true,
        ..NOTHING
    };
    assert_eq!(wanted(settings), KINDS.map(payment).to_vec(),);
}

#[test]
fn joins_and_reminders_have_their_own_settings() {
    let members = NotificationSettings {
        new_members: true,
        ..NOTHING
    };
    assert_eq!(wanted(members), [joined()]);
    let reminders = NotificationSettings {
        payment_reminders: true,
        ..NOTHING
    };
    assert_eq!(wanted(reminders), [reminder()]);
}

#[test]
fn everything_is_wanted_at_first() {
    assert_eq!(wanted(NotificationSettings::default()), all());
}

#[test]
fn whoever_caused_the_event_is_not_notified_and_nobody_twice() {
    let event = NotificationEvent {
        notification: expense(ChangeKind::Created),
        actor: Some(user(2)),
        participants: vec![user(3), user(2), user(1), user(3)],
    };
    assert_eq!(event.recipients(), [user(1), user(3)]);
}

#[test]
fn without_an_actor_every_participant_is_notified() {
    let event = NotificationEvent {
        notification: payment(ChangeKind::Deleted),
        actor: None,
        participants: vec![user(2), user(1)],
    };
    assert_eq!(event.recipients(), [user(1), user(2)]);
}
