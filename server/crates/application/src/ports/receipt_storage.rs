//! Port: where receipt files live, an S3 bucket in production (ADR 0006).

use std::time::Duration;

use async_trait::async_trait;
use bytes::Bytes;

use crate::ports::RepositoryError;

/// Objects are written once under a key and never change.
#[async_trait]
pub trait ReceiptStorage: Send + Sync {
    /// Stores `content` under `key`, replacing what was there.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn put(&self, key: &str, content: Bytes) -> Result<(), RepositoryError>;

    /// `None` if there is no object under `key`.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn get(&self, key: &str) -> Result<Option<Bytes>, RepositoryError>;

    /// Removes the object; a missing one is no error.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn delete(&self, key: &str) -> Result<(), RepositoryError>;

    /// The keys under `prefix` (a folder, ending in `/`) of the objects
    /// written more than `age` ago.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn written_before(
        &self,
        prefix: &str,
        age: Duration,
    ) -> Result<Vec<String>, RepositoryError>;
}
