//! Use case: one of the user's devices (ADR 0008).

use std::sync::Arc;

use domain::{Device, DeviceId, UserId};

use crate::ports::DeviceRepository;
use crate::use_cases::DeviceError;

pub struct GetDevice {
    devices: Arc<dyn DeviceRepository>,
}

impl GetDevice {
    #[must_use]
    pub fn new(devices: Arc<dyn DeviceRepository>) -> Self {
        Self { devices }
    }

    /// # Errors
    ///
    /// [`DeviceError::NotFound`] unless the user has this device,
    /// [`DeviceError::Storage`] if the storage fails.
    pub async fn execute(&self, user: UserId, id: DeviceId) -> Result<Device, DeviceError> {
        self.devices
            .find(user, id)
            .await?
            .ok_or(DeviceError::NotFound)
    }
}
