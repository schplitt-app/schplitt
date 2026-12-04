//! Use case: stop notifying a device, e.g. when the app signs out
//! (ADR 0008).

use std::sync::Arc;

use domain::{DeviceId, UserId};

use crate::ports::DeviceRepository;
use crate::use_cases::DeviceError;

pub struct DeleteDevice {
    devices: Arc<dyn DeviceRepository>,
}

impl DeleteDevice {
    #[must_use]
    pub fn new(devices: Arc<dyn DeviceRepository>) -> Self {
        Self { devices }
    }

    /// # Errors
    ///
    /// [`DeviceError::NotFound`] unless the user has this device,
    /// [`DeviceError::Storage`] if the storage fails.
    pub async fn execute(&self, user: UserId, id: DeviceId) -> Result<(), DeviceError> {
        if self.devices.delete(user, id).await? {
            Ok(())
        } else {
            Err(DeviceError::NotFound)
        }
    }
}
