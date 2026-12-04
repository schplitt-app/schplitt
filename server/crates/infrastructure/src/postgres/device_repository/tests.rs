//! `PgDeviceRepository` against `PostgreSQL`.

use domain::User;

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::user;

fn device_id(n: u128) -> DeviceId {
    DeviceId::from_uuid(Uuid::from_u128(n))
}

fn fcm(token: &str) -> PushAddress {
    PushAddress::new(Transport::Fcm, token, None).unwrap()
}

fn unifiedpush() -> PushAddress {
    let mut p256dh = [9; 65];
    p256dh[0] = 4;
    let keys = WebPushKeys::new(&p256dh, &[3; 16]).unwrap();
    PushAddress::new(
        Transport::UnifiedPush,
        "https://ntfy.example/upAbc",
        Some(keys),
    )
    .unwrap()
}

async fn users(pool: &PgPool) -> (User, User) {
    (
        user(pool, "alice", "Alice").await,
        user(pool, "bob", "Bob").await,
    )
}

async fn ids(pool: &PgPool) -> Vec<(Uuid, Uuid)> {
    sqlx::query_as("SELECT id, user_id FROM devices ORDER BY id")
        .fetch_all(pool)
        .await
        .unwrap()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn registers_reads_updates_and_deletes_devices(pool: PgPool) {
    let (alice, _) = users(&pool).await;
    let devices = PgDeviceRepository::new(pool.clone());
    let created = devices
        .register(alice.id, device_id(1), &unifiedpush())
        .await
        .unwrap();
    let expected = Device {
        id: device_id(1),
        user: alice.id,
        address: unifiedpush(),
        notifications: NotificationSettings::default(),
    };
    assert_eq!(created, Registration::Created(expected.clone()));
    assert_eq!(
        devices.find(alice.id, device_id(1)).await.unwrap(),
        Some(expected.clone())
    );

    let quiet = NotificationSettings {
        payments: false,
        ..NotificationSettings::default()
    };
    let updated = devices
        .update_notifications(alice.id, device_id(1), quiet)
        .await
        .unwrap();
    assert_eq!(updated.unwrap().notifications, quiet);
    let moved = devices
        .register(alice.id, device_id(1), &fcm("token"))
        .await
        .unwrap();
    assert_eq!(
        moved,
        Registration::Updated(Device {
            address: fcm("token"),
            notifications: quiet,
            ..expected
        })
    );

    assert!(devices.delete(alice.id, device_id(1)).await.unwrap());
    assert!(!devices.delete(alice.id, device_id(1)).await.unwrap());
    assert_eq!(devices.find(alice.id, device_id(1)).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn ids_and_tokens_belong_to_one_device(pool: PgPool) {
    let (alice, bob) = users(&pool).await;
    let devices = PgDeviceRepository::new(pool.clone());
    devices
        .register(alice.id, device_id(1), &fcm("phone"))
        .await
        .unwrap();

    let taken = devices.register(bob.id, device_id(1), &fcm("tablet")).await;
    assert!(matches!(taken, Err(WriteError::IdTaken)));
    assert_eq!(devices.find(bob.id, device_id(1)).await.unwrap(), None);
    let quiet = NotificationSettings {
        new_expenses: false,
        ..NotificationSettings::default()
    };
    assert_eq!(
        devices
            .update_notifications(bob.id, device_id(1), quiet)
            .await
            .unwrap(),
        None
    );
    assert!(!devices.delete(bob.id, device_id(1)).await.unwrap());

    // Bob signs in on Alice's phone.
    devices
        .register(bob.id, device_id(2), &fcm("phone"))
        .await
        .unwrap();
    assert_eq!(
        ids(&pool).await,
        [(device_id(2).as_uuid(), bob.id.as_uuid())]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn users_keep_the_devices_seen_last(pool: PgPool) {
    let (alice, bob) = users(&pool).await;
    let devices = PgDeviceRepository::new(pool.clone());
    let count = u128::try_from(MAX_DEVICES_PER_USER).unwrap();
    for n in 1..=count {
        devices
            .register(alice.id, device_id(n), &fcm(&format!("token{n}")))
            .await
            .unwrap();
    }
    devices
        .register(bob.id, device_id(100), &fcm("bobs"))
        .await
        .unwrap();
    devices
        .register(alice.id, device_id(1), &fcm("token1"))
        .await
        .unwrap();
    devices
        .register(alice.id, device_id(50), &fcm("new"))
        .await
        .unwrap();

    let ids: Vec<Uuid> = ids(&pool).await.into_iter().map(|(id, _)| id).collect();
    assert_eq!(ids.len(), MAX_DEVICES_PER_USER + 1);
    assert!(ids.contains(&device_id(1).as_uuid()));
    assert!(!ids.contains(&device_id(2).as_uuid()));
    assert!(ids.contains(&device_id(50).as_uuid()));
    assert!(ids.contains(&device_id(100).as_uuid()));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn registrations_at_the_same_time_keep_the_limit(pool: PgPool) {
    let (alice, _) = users(&pool).await;
    let count = u128::try_from(MAX_DEVICES_PER_USER).unwrap() + 5;
    let mut registrations = tokio::task::JoinSet::new();
    for n in 1..=count {
        let devices = PgDeviceRepository::new(pool.clone());
        registrations.spawn(async move {
            devices
                .register(alice.id, device_id(n), &fcm(&format!("token{n}")))
                .await
        });
    }
    while let Some(result) = registrations.join_next().await {
        result.unwrap().unwrap();
    }
    assert_eq!(ids(&pool).await.len(), MAX_DEVICES_PER_USER);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_the_devices_of_users(pool: PgPool) {
    let (alice, bob) = users(&pool).await;
    let carol = user(&pool, "carol", "Carol").await;
    let devices = PgDeviceRepository::new(pool.clone());
    devices
        .register(alice.id, device_id(1), &fcm("a"))
        .await
        .unwrap();
    devices
        .register(bob.id, device_id(2), &unifiedpush())
        .await
        .unwrap();
    devices
        .register(carol.id, device_id(3), &fcm("c"))
        .await
        .unwrap();

    let mut listed = devices.list_for_users(&[alice.id, bob.id]).await.unwrap();
    listed.sort_by_key(|device| device.id);

    assert_eq!(listed.len(), 2);
    assert_eq!(listed[0].id, device_id(1));
    assert_eq!(listed[1].address, unifiedpush());
    assert_eq!(devices.list_for_users(&[]).await.unwrap(), []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn removes_unreachable_devices_that_kept_their_token(pool: PgPool) {
    let (alice, _) = users(&pool).await;
    let devices = PgDeviceRepository::new(pool.clone());
    devices
        .register(alice.id, device_id(1), &fcm("old"))
        .await
        .unwrap();
    devices
        .register(alice.id, device_id(2), &fcm("gone"))
        .await
        .unwrap();
    devices
        .register(alice.id, device_id(1), &fcm("new"))
        .await
        .unwrap();

    let kept = devices
        .delete_unreachable(device_id(1), "old")
        .await
        .unwrap();
    let removed = devices
        .delete_unreachable(device_id(2), "gone")
        .await
        .unwrap();

    assert!(!kept);
    assert!(removed);

    let left: Vec<Uuid> = ids(&pool).await.into_iter().map(|(id, _)| id).collect();
    assert_eq!(left, [device_id(1).as_uuid()]);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deletes_devices_not_seen_for_the_retention_period(pool: PgPool) {
    let (alice, _) = users(&pool).await;
    let devices = PgDeviceRepository::new(pool.clone());
    for (n, token) in [(1, "recent"), (2, "almost"), (3, "stale")] {
        devices
            .register(alice.id, device_id(n), &fcm(token))
            .await
            .unwrap();
    }
    for (n, days) in [
        (2, DEVICE_RETENTION_DAYS - 1),
        (3, DEVICE_RETENTION_DAYS + 1),
    ] {
        sqlx::query(
            "UPDATE devices SET last_seen_at = now() - make_interval(days => $2) WHERE id = $1",
        )
        .bind(device_id(n).as_uuid())
        .bind(i32::try_from(days).unwrap())
        .execute(&pool)
        .await
        .unwrap();
    }

    assert_eq!(devices.delete_unseen().await.unwrap(), 1);

    let left: Vec<Uuid> = ids(&pool).await.into_iter().map(|(id, _)| id).collect();
    assert_eq!(left, [device_id(1).as_uuid(), device_id(2).as_uuid()]);
}
