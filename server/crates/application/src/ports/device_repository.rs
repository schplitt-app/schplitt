//! Port: the devices of users, where notifications go (ADR 0008).

use async_trait::async_trait;
use domain::{Device, DeviceId, NotificationSettings, PushAddress, UserId};

use crate::ports::{RepositoryError, WriteError};

/// What registering did.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Registration {
    Created(Device),
    /// The device existed; its address changed or stayed, its settings
    /// stayed.
    Updated(Device),
}

#[async_trait]
pub trait DeviceRepository: Send + Sync {
    /// Registers the user's device, or gives it a new address, and records
    /// that it was seen now. A new device starts with every kind of
    /// notification on. Another device with the same token loses it, so a
    /// phone that signs in with another account moves its token. If the
    /// user then has more than [`MAX_DEVICES_PER_USER`] devices, the ones
    /// seen longest ago go.
    ///
    /// # Errors
    ///
    /// [`WriteError::IdTaken`] if another user has a device with this ID,
    /// [`WriteError::Storage`] if the storage fails.
    ///
    /// [`MAX_DEVICES_PER_USER`]: domain::MAX_DEVICES_PER_USER
    async fn register(
        &self,
        user: UserId,
        id: DeviceId,
        address: &PushAddress,
    ) -> Result<Registration, WriteError>;

    /// The user's device; `None` if it does not exist or is another
    /// user's.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, user: UserId, id: DeviceId) -> Result<Option<Device>, RepositoryError>;

    /// Replaces what the device is notified about; `None` as for
    /// [`DeviceRepository::find`].
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn update_notifications(
        &self,
        user: UserId,
        id: DeviceId,
        notifications: NotificationSettings,
    ) -> Result<Option<Device>, RepositoryError>;

    /// Removes the user's device; `false` if there was none to remove.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn delete(&self, user: UserId, id: DeviceId) -> Result<bool, RepositoryError>;

    /// Every device of the users.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list_for_users(&self, users: &[UserId]) -> Result<Vec<Device>, RepositoryError>;

    /// Removes a device its push service no longer reaches, unless it
    /// registered another token since; `false` if nothing was removed.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn delete_unreachable(&self, id: DeviceId, token: &str) -> Result<bool, RepositoryError>;
}
