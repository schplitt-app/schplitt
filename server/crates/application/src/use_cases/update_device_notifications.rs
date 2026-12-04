//! Use case: choose what a device is notified about (ADR 0008).

use std::sync::Arc;

use domain::{Device, DeviceId, NotificationSettings, UserId};

use crate::ports::DeviceRepository;
use crate::use_cases::DeviceError;

pub struct UpdateDeviceNotifications {
    devices: Arc<dyn DeviceRepository>,
}

impl UpdateDeviceNotifications {
    #[must_use]
    pub fn new(devices: Arc<dyn DeviceRepository>) -> Self {
        Self { devices }
    }

    /// # Errors
    ///
    /// [`DeviceError::NotFound`] unless the user has this device,
    /// [`DeviceError::Storage`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        id: DeviceId,
        notifications: NotificationSettings,
    ) -> Result<Device, DeviceError> {
        self.devices
            .update_notifications(user, id, notifications)
            .await?
            .ok_or(DeviceError::NotFound)
    }
}
