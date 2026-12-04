//! `ReceiptStorage` adapter: receipt files in an S3 bucket.

use std::fmt;

use application::ports::{ReceiptStorage, RepositoryError};
use async_trait::async_trait;
use bytes::Bytes;
use object_store::aws::{AmazonS3, AmazonS3Builder};
use object_store::path::Path;
use object_store::{ObjectStoreExt, PutPayload};

/// Where the bucket is and how to sign in to it.
#[derive(Clone)]
pub struct S3Config {
    /// The S3 API's URL, e.g. `http://seaweedfs:8333`; `None` for Amazon
    /// S3. Buckets are addressed by path, as self-hosted stores expect.
    pub endpoint: Option<String>,
    pub bucket: String,
    pub region: String,
    pub access_key_id: String,
    /// A secret; the `Debug` output hides it.
    pub secret_access_key: String,
}

impl fmt::Debug for S3Config {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("S3Config")
            .field("endpoint", &self.endpoint)
            .field("bucket", &self.bucket)
            .field("region", &self.region)
            .field("access_key_id", &self.access_key_id)
            .finish_non_exhaustive()
    }
}

#[derive(Debug, thiserror::Error)]
#[error("cannot set up the receipt storage")]
pub struct StorageSetupError(#[source] object_store::Error);

pub struct S3ReceiptStorage {
    store: AmazonS3,
}

impl S3ReceiptStorage {
    /// Connects lazily: errors in the address or credentials show with the
    /// first request.
    ///
    /// # Errors
    ///
    /// [`StorageSetupError`] if the configuration is incomplete or the
    /// endpoint is no URL.
    pub fn new(config: &S3Config) -> Result<Self, StorageSetupError> {
        let mut builder = AmazonS3Builder::new()
            .with_bucket_name(&config.bucket)
            .with_region(&config.region)
            .with_access_key_id(&config.access_key_id)
            .with_secret_access_key(&config.secret_access_key);
        if let Some(endpoint) = &config.endpoint {
            builder = builder
                .with_endpoint(endpoint)
                .with_allow_http(endpoint.starts_with("http://"));
        }
        Ok(Self {
            store: builder.build().map_err(StorageSetupError)?,
        })
    }
}

fn storage(error: object_store::Error) -> RepositoryError {
    RepositoryError(Box::new(error))
}

#[async_trait]
impl ReceiptStorage for S3ReceiptStorage {
    async fn put(&self, key: &str, content: Bytes) -> Result<(), RepositoryError> {
        self.store
            .put(&Path::from(key), PutPayload::from(content))
            .await
            .map_err(storage)?;
        Ok(())
    }

    async fn get(&self, key: &str) -> Result<Option<Bytes>, RepositoryError> {
        match self.store.get(&Path::from(key)).await {
            Ok(found) => Ok(Some(found.bytes().await.map_err(storage)?)),
            Err(object_store::Error::NotFound { .. }) => Ok(None),
            Err(error) => Err(storage(error)),
        }
    }

    async fn delete(&self, key: &str) -> Result<(), RepositoryError> {
        match self.store.delete(&Path::from(key)).await {
            Ok(()) | Err(object_store::Error::NotFound { .. }) => Ok(()),
            Err(error) => Err(storage(error)),
        }
    }
}

#[cfg(test)]
mod tests;
