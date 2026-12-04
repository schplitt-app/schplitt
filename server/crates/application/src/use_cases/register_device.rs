//! Use case: register a device for push notifications, or give it a new
//! address (ADR 0008).

use std::sync::Arc;

use domain::{DeviceId, PushAddress, UserId};

use crate::ports::{DeviceRepository, Registration};
use crate::use_cases::DeviceError;

pub struct RegisterDevice {
    devices: Arc<dyn DeviceRepository>,
}

impl RegisterDevice {
    #[must_use]
    pub fn new(devices: Arc<dyn DeviceRepository>) -> Self {
        Self { devices }
    }

    /// Apps register on every start and whenever their token changes, so
    /// devices that are no longer used can be told apart.
    ///
    /// # Errors
    ///
    /// [`DeviceError::IdTaken`] if another user has a device with this ID,
    /// [`DeviceError::Storage`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        id: DeviceId,
        address: &PushAddress,
    ) -> Result<Registration, DeviceError> {
        Ok(self.devices.register(user, id, address).await?)
    }
}

#[cfg(test)]
mod tests;
