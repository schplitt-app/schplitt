//! Unit tests for sending notifications.

use domain::{
    ChangeKind, DeviceId, ExpenseId, GroupId, MemberId, Notification, NotificationEvent,
    NotificationSettings, PaymentId, PushAddress, Subject, Transport, WebPushKeys,
};
use uuid::Uuid;

use super::*;
use crate::testing::{InMemoryChangeFeed, InMemoryDeviceRepository, RecordingPushSender};

fn user(n: u128) -> UserId {
    UserId::from_uuid(Uuid::from_u128(n))
}

fn device_id(n: u128) -> DeviceId {
    DeviceId::from_uuid(Uuid::from_u128(n))
}

fn fcm(token: &str) -> PushAddress {
    PushAddress::new(Transport::Fcm, token, None).unwrap()
}

fn unifiedpush(endpoint: &str) -> PushAddress {
    let keys = WebPushKeys::new(&[4; 65], &[0; 16]).unwrap();
    PushAddress::new(Transport::UnifiedPush, endpoint, Some(keys)).unwrap()
}

fn expense(kind: ChangeKind) -> Notification {
    Notification {
        group: GroupId::from_uuid(Uuid::from_u128(100)),
        subject: Subject::Expense(ExpenseId::from_uuid(Uuid::from_u128(200)), kind),
    }
}

fn payment() -> Notification {
    Notification {
        group: GroupId::from_uuid(Uuid::from_u128(100)),
        subject: Subject::Payment(
            PaymentId::from_uuid(Uuid::from_u128(300)),
            ChangeKind::Created,
        ),
    }
}

fn joined() -> Notification {
    Notification {
        group: GroupId::from_uuid(Uuid::from_u128(100)),
        subject: Subject::MemberJoined(MemberId::from_uuid(Uuid::from_u128(400))),
    }
}

fn reminder() -> Notification {
    Notification {
        group: GroupId::from_uuid(Uuid::from_u128(100)),
        subject: Subject::PaymentReminder(MemberId::from_uuid(Uuid::from_u128(500))),
    }
}

struct Setup {
    feed: Arc<InMemoryChangeFeed>,
    devices: Arc<InMemoryDeviceRepository>,
    sender: Arc<RecordingPushSender>,
    send: SendNotifications,
}

fn setup(transports: &[Transport]) -> Setup {
    let feed = Arc::new(InMemoryChangeFeed::default());
    let devices = Arc::new(InMemoryDeviceRepository::default());
    let sender = Arc::new(RecordingPushSender::reaching(transports));
    let send = SendNotifications::new(feed.clone(), devices.clone(), sender.clone());
    Setup {
        feed,
        devices,
        sender,
        send,
    }
}

impl Setup {
    async fn register(&self, user: UserId, id: DeviceId, address: &PushAddress) {
        self.devices.register(user, id, address).await.unwrap();
    }

    /// The tokens messages went to, with what they said, in order.
    fn sent(&self) -> Vec<(String, Notification)> {
        self.sender
            .sent()
            .into_iter()
            .map(|message| (message.address.token().to_owned(), message.notification))
            .collect()
    }
}

#[tokio::test]
async fn notifies_every_device_of_the_participants_but_not_the_author() {
    let setup = setup(&[Transport::Fcm, Transport::UnifiedPush]);
    setup.register(user(1), device_id(1), &fcm("alice")).await;
    setup
        .register(user(2), device_id(2), &fcm("bob-phone"))
        .await;
    setup
        .register(
            user(2),
            device_id(3),
            &unifiedpush("https://push.example/bob"),
        )
        .await;
    setup.register(user(3), device_id(4), &fcm("carol")).await;
    setup.feed.add(NotificationEvent {
        notification: expense(ChangeKind::Created),
        actor: Some(user(1)),
        participants: vec![user(1), user(2)],
    });

    let sent = setup.send.execute().await.unwrap();

    assert_eq!(
        sent,
        SentNotifications {
            sent: 2,
            failed: 0,
            removed: 0
        }
    );
    let mut tokens: Vec<String> = setup.sent().into_iter().map(|(token, _)| token).collect();
    tokens.sort();
    assert_eq!(tokens, ["bob-phone", "https://push.example/bob"]);
}

#[tokio::test]
async fn devices_get_only_what_their_settings_want() {
    let setup = setup(&[Transport::Fcm]);
    setup.register(user(2), device_id(2), &fcm("bob")).await;
    setup
        .devices
        .update_notifications(
            user(2),
            device_id(2),
            NotificationSettings {
                new_expenses: false,
                changed_expenses: true,
                payments: false,
                new_members: false,
                payment_reminders: true,
            },
        )
        .await
        .unwrap();
    for notification in [
        expense(ChangeKind::Created),
        expense(ChangeKind::Deleted),
        payment(),
        joined(),
        reminder(),
    ] {
        setup.feed.add(NotificationEvent {
            notification,
            actor: Some(user(1)),
            participants: vec![user(2)],
        });
    }

    setup.send.execute().await.unwrap();

    assert_eq!(
        setup.sent(),
        [
            ("bob".to_owned(), expense(ChangeKind::Deleted)),
            ("bob".to_owned(), reminder()),
        ]
    );
}

#[tokio::test]
async fn devices_the_server_cannot_reach_are_left_out() {
    // Without a push gateway, only UnifiedPush works.
    let setup = setup(&[Transport::UnifiedPush]);
    setup.register(user(2), device_id(2), &fcm("bob")).await;
    setup.feed.add(NotificationEvent {
        notification: payment(),
        actor: None,
        participants: vec![user(2)],
    });

    let sent = setup.send.execute().await.unwrap();

    assert_eq!(sent, SentNotifications::default());
    assert_eq!(setup.sender.sent(), []);
}

#[tokio::test]
async fn devices_their_push_service_no_longer_knows_are_removed() {
    let setup = setup(&[Transport::Fcm]);
    setup.register(user(2), device_id(2), &fcm("gone")).await;
    setup.register(user(2), device_id(3), &fcm("broken")).await;
    setup.register(user(3), device_id(4), &fcm("fine")).await;
    setup.sender.answer("gone", PushOutcome::Unreachable);
    setup.sender.answer("broken", PushOutcome::Failed);
    // Two changes, so the unreachable device gets two messages.
    for kind in [ChangeKind::Created, ChangeKind::Changed] {
        setup.feed.add(NotificationEvent {
            notification: expense(kind),
            actor: Some(user(1)),
            participants: vec![user(2), user(3)],
        });
    }

    let sent = setup.send.execute().await.unwrap();

    assert_eq!(
        sent,
        SentNotifications {
            sent: 2,
            failed: 4,
            removed: 1
        }
    );
    let left: Vec<DeviceId> = setup.devices.all().iter().map(|d| d.id).collect();
    assert_eq!(left, [device_id(3), device_id(4)]);
}

#[tokio::test]
async fn a_device_that_registered_a_new_token_meanwhile_stays() {
    let setup = setup(&[Transport::Fcm]);
    setup.register(user(2), device_id(2), &fcm("new")).await;

    let removed = setup
        .devices
        .delete_unreachable(device_id(2), "old")
        .await
        .unwrap();

    assert!(!removed);
    assert_eq!(setup.devices.all().len(), 1);
}

#[tokio::test]
async fn nothing_is_sent_without_changes_or_recipients() {
    let setup = setup(&[Transport::Fcm]);
    setup.register(user(1), device_id(1), &fcm("alice")).await;
    assert_eq!(
        setup.send.execute().await.unwrap(),
        SentNotifications::default()
    );
    setup.feed.add(NotificationEvent {
        notification: payment(),
        actor: Some(user(1)),
        participants: vec![user(1)],
    });

    assert_eq!(
        setup.send.execute().await.unwrap(),
        SentNotifications::default()
    );
    assert_eq!(setup.sender.sent(), []);
}
