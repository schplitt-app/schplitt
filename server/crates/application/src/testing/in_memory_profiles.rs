//! `ProfileRepository` in memory.

use std::collections::HashMap;
use std::sync::Mutex;

use async_trait::async_trait;
use domain::{User, UserId};

use crate::ports::{ProfileRepository, ProfileUpdate, RepositoryError};

#[derive(Default)]
pub struct InMemoryProfiles {
    users: Mutex<HashMap<UserId, User>>,
}

impl InMemoryProfiles {
    /// Stores `user`, replacing one with the same ID.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn insert(&self, user: User) {
        self.users.lock().unwrap().insert(user.id, user);
    }

    /// The stored user with this ID.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn get(&self, id: UserId) -> Option<User> {
        self.users.lock().unwrap().get(&id).cloned()
    }
}

#[async_trait]
impl ProfileRepository for InMemoryProfiles {
    async fn update(
        &self,
        user: UserId,
        update: &ProfileUpdate,
    ) -> Result<Option<User>, RepositoryError> {
        let mut users = self.users.lock().unwrap();
        let Some(stored) = users.get_mut(&user) else {
            return Ok(None);
        };
        if let Some(name) = &update.display_name {
            name.as_str().clone_into(&mut stored.display_name);
        }
        if let Some(currency) = update.default_currency {
            stored.default_currency = currency;
        }
        Ok(Some(stored.clone()))
    }
}
