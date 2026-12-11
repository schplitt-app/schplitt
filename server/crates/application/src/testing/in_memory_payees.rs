//! `PayeeRepository` in memory.

use std::collections::HashMap;
use std::sync::Mutex;

use async_trait::async_trait;
use domain::{PayeeDetails, UserId};

use crate::ports::{PayeeRepository, RepositoryError};

#[derive(Default)]
pub struct InMemoryPayees {
    details: Mutex<HashMap<UserId, PayeeDetails>>,
}

#[async_trait]
impl PayeeRepository for InMemoryPayees {
    async fn find(&self, user: UserId) -> Result<PayeeDetails, RepositoryError> {
        Ok(self
            .details
            .lock()
            .unwrap()
            .get(&user)
            .cloned()
            .unwrap_or_default())
    }

    async fn save(&self, user: UserId, details: &PayeeDetails) -> Result<(), RepositoryError> {
        let mut stored = self.details.lock().unwrap();
        if details.is_empty() {
            stored.remove(&user);
        } else {
            stored.insert(user, details.clone());
        }
        Ok(())
    }
}
