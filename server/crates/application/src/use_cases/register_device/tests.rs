//! Unit tests for devices: registering, settings and deleting.

use domain::{Device, MAX_DEVICES_PER_USER, NotificationSettings, PushAddress, Transport, UserId};
use uuid::Uuid;

use super::*;
use crate::testing::{InMemoryDeviceRepository, user};
use crate::use_cases::{DeleteDevice, GetDevice, UpdateDeviceNotifications};

fn device_id(n: u128) -> DeviceId {
    DeviceId::from_uuid(Uuid::from_u128(n))
}

fn fcm(token: &str) -> PushAddress {
    PushAddress::new(Transport::Fcm, token, None).unwrap()
}

fn alice() -> UserId {
    user(1, "Alice").id
}

fn bob() -> UserId {
    user(2, "Bob").id
}

async fn register(
    devices: &Arc<InMemoryDeviceRepository>,
    user: UserId,
    id: DeviceId,
    token: &str,
) -> Result<Registration, DeviceError> {
    RegisterDevice::new(devices.clone())
        .execute(user, id, &fcm(token))
        .await
}

#[tokio::test]
async fn registers_a_device_and_updates_its_token() {
    let devices = Arc::new(InMemoryDeviceRepository::default());
    let created = register(&devices, alice(), device_id(1), "first")
        .await
        .unwrap();
    let expected = Device {
        id: device_id(1),
        user: alice(),
        address: fcm("first"),
        notifications: NotificationSettings::default(),
    };
    assert_eq!(created, Registration::Created(expected.clone()));

    let quiet = NotificationSettings {
        changed_expenses: false,
        ..NotificationSettings::default()
    };
    UpdateDeviceNotifications::new(devices.clone())
        .execute(alice(), device_id(1), quiet)
        .await
        .unwrap();
    // A new token keeps the settings.
    let updated = register(&devices, alice(), device_id(1), "second")
        .await
        .unwrap();
    assert_eq!(
        updated,
        Registration::Updated(Device {
            address: fcm("second"),
            notifications: quiet,
            ..expected
        })
    );
}

#[tokio::test]
async fn a_token_moves_to_the_device_that_registers_it() {
    let devices = Arc::new(InMemoryDeviceRepository::default());
    register(&devices, alice(), device_id(1), "phone")
        .await
        .unwrap();
    // Bob signs in on the same phone.
    register(&devices, bob(), device_id(2), "phone")
        .await
        .unwrap();
    let all = devices.all();
    assert_eq!(all.len(), 1);
    assert_eq!((all[0].id, all[0].user), (device_id(2), bob()));
}

#[tokio::test]
async fn another_users_device_id_is_taken_and_hidden() {
    let devices = Arc::new(InMemoryDeviceRepository::default());
    register(&devices, alice(), device_id(1), "phone")
        .await
        .unwrap();
    let taken = register(&devices, bob(), device_id(1), "tablet").await;
    assert!(matches!(taken, Err(DeviceError::IdTaken)));

    let found = GetDevice::new(devices.clone())
        .execute(bob(), device_id(1))
        .await;
    assert!(matches!(found, Err(DeviceError::NotFound)));
    let updated = UpdateDeviceNotifications::new(devices.clone())
        .execute(bob(), device_id(1), NotificationSettings::default())
        .await;
    assert!(matches!(updated, Err(DeviceError::NotFound)));
    let deleted = DeleteDevice::new(devices.clone())
        .execute(bob(), device_id(1))
        .await;
    assert!(matches!(deleted, Err(DeviceError::NotFound)));
    assert_eq!(devices.all().len(), 1);
}

#[tokio::test]
async fn users_keep_the_devices_seen_last() {
    let devices = Arc::new(InMemoryDeviceRepository::default());
    let count = u128::try_from(MAX_DEVICES_PER_USER).unwrap();
    for n in 1..=count {
        register(&devices, alice(), device_id(n), &format!("token{n}"))
            .await
            .unwrap();
    }
    register(&devices, bob(), device_id(100), "bobs")
        .await
        .unwrap();
    // Device 1 is seen again, so device 2 goes when another one comes.
    register(&devices, alice(), device_id(1), "token1")
        .await
        .unwrap();
    register(&devices, alice(), device_id(50), "new")
        .await
        .unwrap();

    let ids: Vec<DeviceId> = devices.all().iter().map(|device| device.id).collect();
    assert_eq!(ids.len(), MAX_DEVICES_PER_USER + 1);
    assert!(ids.contains(&device_id(1)));
    assert!(!ids.contains(&device_id(2)));
    assert!(ids.contains(&device_id(50)));
    assert!(ids.contains(&device_id(100)));
}

#[tokio::test]
async fn deleting_stops_notifying_the_device() {
    let devices = Arc::new(InMemoryDeviceRepository::default());
    register(&devices, alice(), device_id(1), "phone")
        .await
        .unwrap();
    DeleteDevice::new(devices.clone())
        .execute(alice(), device_id(1))
        .await
        .unwrap();
    assert_eq!(devices.all(), []);
    let again = DeleteDevice::new(devices.clone())
        .execute(alice(), device_id(1))
        .await;
    assert!(matches!(again, Err(DeviceError::NotFound)));
}
