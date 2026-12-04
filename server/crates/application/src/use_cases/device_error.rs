//! Why a use case on a device did not succeed.

use crate::ports::{RepositoryError, WriteError};

#[derive(Debug, thiserror::Error)]
pub enum DeviceError {
    /// The device does not exist or is another user's; the two are not
    /// told apart.
    #[error("not found")]
    NotFound,
    /// Another user has a device with the ID the app chose.
    #[error("the ID is taken")]
    IdTaken,
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

impl From<WriteError> for DeviceError {
    fn from(error: WriteError) -> Self {
        match error {
            WriteError::IdTaken => Self::IdTaken,
            WriteError::Storage(error) => Self::Storage(error),
            other => Self::Storage(RepositoryError(Box::new(other))),
        }
    }
}
