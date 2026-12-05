//! `PendingAccountRepository` in memory.

use std::sync::Mutex;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use domain::{User, UserId};

use crate::ports::{PendingAccount, PendingAccountRepository, RepositoryError};

/// Accounts waiting, and whether each was declined.
#[derive(Default)]
pub struct InMemoryPendingAccounts {
    waiting: Mutex<Vec<(PendingAccount, bool)>>,
}

impl InMemoryPendingAccounts {
    /// Lets `user` wait for approval, registered at `registered_at`.
    ///
    /// # Panics
    ///
    /// If a test panicked while holding the lock.
    pub fn wait(&self, user: &User, registered_at: DateTime<Utc>) {
        self.waiting.lock().unwrap().push((
            PendingAccount {
                user: User {
                    approved: false,
                    ..user.clone()
                },
                registered_at,
            },
            false,
        ));
    }
}

#[async_trait]
impl PendingAccountRepository for InMemoryPendingAccounts {
    async fn list(&self) -> Result<Vec<PendingAccount>, RepositoryError> {
        let mut waiting: Vec<_> = self
            .waiting
            .lock()
            .unwrap()
            .iter()
            .map(|(account, _)| account.clone())
            .collect();
        waiting.sort_by_key(|account| account.registered_at);
        Ok(waiting)
    }

    async fn find(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        Ok(self
            .waiting
            .lock()
            .unwrap()
            .iter()
            .find(|(account, _)| account.user.id == user)
            .map(|(account, _)| account.user.clone()))
    }

    async fn approve(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        let mut waiting = self.waiting.lock().unwrap();
        let Some(index) = waiting
            .iter()
            .position(|(account, declined)| account.user.id == user && !declined)
        else {
            return Ok(None);
        };
        let (account, _) = waiting.remove(index);
        Ok(Some(User {
            approved: true,
            ..account.user
        }))
    }

    async fn decline(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        let mut waiting = self.waiting.lock().unwrap();
        let Some((account, declined)) = waiting
            .iter_mut()
            .find(|(account, _)| account.user.id == user)
        else {
            return Ok(None);
        };
        *declined = true;
        Ok(Some(account.user.clone()))
    }
}
