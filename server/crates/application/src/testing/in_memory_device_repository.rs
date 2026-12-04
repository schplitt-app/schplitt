//! `DeviceRepository` in memory, with the same rules as the database:
//! one device per token, IDs that belong to one user, and at most
//! [`MAX_DEVICES_PER_USER`] devices per user.

use std::sync::Mutex;

use async_trait::async_trait;
use domain::{Device, DeviceId, MAX_DEVICES_PER_USER, NotificationSettings, PushAddress, UserId};

use crate::ports::{DeviceRepository, Registration, RepositoryError, WriteError};

#[derive(Default)]
pub struct InMemoryDeviceRepository {
    state: Mutex<State>,
}

#[derive(Default)]
struct State {
    /// Stands in for the time: registering counts up.
    clock: u64,
    /// With when each was last seen.
    devices: Vec<(Device, u64)>,
}

impl InMemoryDeviceRepository {
    /// Every device of every user, ordered by ID.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn all(&self) -> Vec<Device> {
        let mut devices: Vec<Device> = self
            .state
            .lock()
            .unwrap()
            .devices
            .iter()
            .map(|(device, _)| device.clone())
            .collect();
        devices.sort_by_key(|device| device.id);
        devices
    }
}

#[async_trait]
impl DeviceRepository for InMemoryDeviceRepository {
    async fn register(
        &self,
        user: UserId,
        id: DeviceId,
        address: &PushAddress,
    ) -> Result<Registration, WriteError> {
        let mut state = self.state.lock().unwrap();
        if state
            .devices
            .iter()
            .any(|(device, _)| device.id == id && device.user != user)
        {
            return Err(WriteError::IdTaken);
        }
        state
            .devices
            .retain(|(device, _)| device.id == id || device.address.token() != address.token());
        state.clock += 1;
        let now = state.clock;
        let registration = if let Some((device, seen)) =
            state.devices.iter_mut().find(|(device, _)| device.id == id)
        {
            device.address = address.clone();
            *seen = now;
            Registration::Updated(device.clone())
        } else {
            let device = Device {
                id,
                user,
                address: address.clone(),
                notifications: NotificationSettings::default(),
            };
            state.devices.push((device.clone(), now));
            Registration::Created(device)
        };
        let mut seen: Vec<u64> = state
            .devices
            .iter()
            .filter(|(device, _)| device.user == user)
            .map(|(_, seen)| *seen)
            .collect();
        seen.sort_unstable_by(|a, b| b.cmp(a));
        if let Some(&oldest_kept) = seen.get(MAX_DEVICES_PER_USER - 1) {
            state
                .devices
                .retain(|(device, seen)| device.user != user || *seen >= oldest_kept);
        }
        Ok(registration)
    }

    async fn find(&self, user: UserId, id: DeviceId) -> Result<Option<Device>, RepositoryError> {
        let state = self.state.lock().unwrap();
        Ok(state
            .devices
            .iter()
            .find(|(device, _)| device.id == id && device.user == user)
            .map(|(device, _)| device.clone()))
    }

    async fn update_notifications(
        &self,
        user: UserId,
        id: DeviceId,
        notifications: NotificationSettings,
    ) -> Result<Option<Device>, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        Ok(state
            .devices
            .iter_mut()
            .find(|(device, _)| device.id == id && device.user == user)
            .map(|(device, _)| {
                device.notifications = notifications;
                device.clone()
            }))
    }

    async fn delete(&self, user: UserId, id: DeviceId) -> Result<bool, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        let before = state.devices.len();
        state
            .devices
            .retain(|(device, _)| device.id != id || device.user != user);
        Ok(state.devices.len() < before)
    }

    async fn list_for_users(&self, users: &[UserId]) -> Result<Vec<Device>, RepositoryError> {
        let state = self.state.lock().unwrap();
        Ok(state
            .devices
            .iter()
            .filter(|(device, _)| users.contains(&device.user))
            .map(|(device, _)| device.clone())
            .collect())
    }

    async fn delete_unreachable(&self, id: DeviceId, token: &str) -> Result<bool, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        let before = state.devices.len();
        state
            .devices
            .retain(|(device, _)| device.id != id || device.address.token() != token);
        Ok(state.devices.len() < before)
    }
}
