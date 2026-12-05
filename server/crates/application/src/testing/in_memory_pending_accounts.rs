//! `PendingAccountRepository` in memory.

use std::sync::Mutex;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use domain::{User, UserId};

use crate::ports::{PendingAccount, PendingAccountRepository, RepositoryError};

#[derive(Default)]
pub struct InMemoryPendingAccounts {
    waiting: Mutex<Vec<PendingAccount>>,
}

impl InMemoryPendingAccounts {
    /// Lets `user` wait for approval, registered at `registered_at`.
    ///
    /// # Panics
    ///
    /// If a test panicked while holding the lock.
    pub fn wait(&self, user: &User, registered_at: DateTime<Utc>) {
        self.waiting.lock().unwrap().push(PendingAccount {
            user: User {
                approved: false,
                ..user.clone()
            },
            registered_at,
        });
    }
}

#[async_trait]
impl PendingAccountRepository for InMemoryPendingAccounts {
    async fn list(&self) -> Result<Vec<PendingAccount>, RepositoryError> {
        let mut waiting = self.waiting.lock().unwrap().clone();
        waiting.sort_by_key(|account| account.registered_at);
        Ok(waiting)
    }

    async fn find(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        Ok(self
            .waiting
            .lock()
            .unwrap()
            .iter()
            .find(|account| account.user.id == user)
            .map(|account| account.user.clone()))
    }

    async fn approve(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        let mut waiting = self.waiting.lock().unwrap();
        let Some(index) = waiting.iter().position(|account| account.user.id == user) else {
            return Ok(None);
        };
        let account = waiting.remove(index);
        Ok(Some(User {
            approved: true,
            ..account.user
        }))
    }
}
