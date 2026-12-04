//! `ChangeFeed` in memory: tests add the changes the next call takes.

use std::sync::Mutex;

use async_trait::async_trait;
use domain::NotificationEvent;

use crate::ports::{ChangeFeed, RepositoryError};

#[derive(Default)]
pub struct InMemoryChangeFeed {
    changes: Mutex<Vec<NotificationEvent>>,
}

impl InMemoryChangeFeed {
    /// Adds a change for the next call to take.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn add(&self, change: NotificationEvent) {
        self.changes.lock().unwrap().push(change);
    }
}

#[async_trait]
impl ChangeFeed for InMemoryChangeFeed {
    async fn take(&self) -> Result<Vec<NotificationEvent>, RepositoryError> {
        Ok(std::mem::take(&mut *self.changes.lock().unwrap()))
    }
}
