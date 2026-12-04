//! [`ReceiptStorage`] in memory.

use std::collections::BTreeMap;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;
use bytes::Bytes;

use crate::ports::{ReceiptStorage, RepositoryError};

#[derive(Default)]
pub struct InMemoryReceiptStorage {
    objects: Mutex<BTreeMap<String, Bytes>>,
    /// Every call fails with a storage error while set.
    pub broken: AtomicBool,
}

impl InMemoryReceiptStorage {
    /// The keys of the stored objects, in order.
    ///
    /// # Panics
    ///
    /// If another test thread panicked while holding the lock.
    #[must_use]
    pub fn keys(&self) -> Vec<String> {
        self.objects.lock().unwrap().keys().cloned().collect()
    }

    fn check(&self) -> Result<(), RepositoryError> {
        if self.broken.load(Ordering::SeqCst) {
            return Err(RepositoryError("storage is broken".into()));
        }
        Ok(())
    }
}

#[async_trait]
impl ReceiptStorage for InMemoryReceiptStorage {
    async fn put(&self, key: &str, content: Bytes) -> Result<(), RepositoryError> {
        self.check()?;
        self.objects.lock().unwrap().insert(key.to_owned(), content);
        Ok(())
    }

    async fn get(&self, key: &str) -> Result<Option<Bytes>, RepositoryError> {
        self.check()?;
        Ok(self.objects.lock().unwrap().get(key).cloned())
    }

    async fn delete(&self, key: &str) -> Result<(), RepositoryError> {
        self.check()?;
        self.objects.lock().unwrap().remove(key);
        Ok(())
    }
}
