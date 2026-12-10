//! [`ReceiptStorage`] in memory.

use std::collections::BTreeMap;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, SystemTime};

use async_trait::async_trait;
use bytes::Bytes;

use crate::ports::{ReceiptStorage, RepositoryError};

#[derive(Default)]
pub struct InMemoryReceiptStorage {
    /// Each object with when it was written.
    objects: Mutex<BTreeMap<String, (Bytes, SystemTime)>>,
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

    /// Makes the object look written `age` earlier than it was.
    ///
    /// # Panics
    ///
    /// If there is no such object, or another test thread panicked while
    /// holding the lock.
    pub fn backdate(&self, key: &str, age: Duration) {
        let mut objects = self.objects.lock().unwrap();
        let (_, written) = objects.get_mut(key).unwrap();
        *written -= age;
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
        self.objects
            .lock()
            .unwrap()
            .insert(key.to_owned(), (content, SystemTime::now()));
        Ok(())
    }

    async fn get(&self, key: &str) -> Result<Option<Bytes>, RepositoryError> {
        self.check()?;
        Ok(self
            .objects
            .lock()
            .unwrap()
            .get(key)
            .map(|(content, _)| content.clone()))
    }

    async fn delete(&self, key: &str) -> Result<(), RepositoryError> {
        self.check()?;
        self.objects.lock().unwrap().remove(key);
        Ok(())
    }

    async fn written_before(
        &self,
        prefix: &str,
        age: Duration,
    ) -> Result<Vec<String>, RepositoryError> {
        self.check()?;
        let before = SystemTime::now() - age;
        Ok(self
            .objects
            .lock()
            .unwrap()
            .iter()
            .filter(|(key, (_, written))| key.starts_with(prefix) && *written < before)
            .map(|(key, _)| key.clone())
            .collect())
    }
}
