//! [`ProcessedMutationRepository`] in memory. Claims do not wait for each
//! other; tests send one mutation at a time.

use std::collections::HashSet;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use domain::UserId;

use crate::ports::{MutationClaim, MutationId, ProcessedMutationRepository, RepositoryError};

type Processed = Arc<Mutex<HashSet<(UserId, MutationId)>>>;

#[derive(Default)]
pub struct InMemoryProcessedMutations {
    processed: Processed,
    /// Recording fails with a storage error while set.
    pub broken: Arc<AtomicBool>,
}

impl InMemoryProcessedMutations {
    /// Whether the mutation was recorded.
    ///
    /// # Panics
    ///
    /// If another test thread panicked while holding the lock.
    #[must_use]
    pub fn contains(&self, user: UserId, id: MutationId) -> bool {
        self.processed.lock().unwrap().contains(&(user, id))
    }
}

struct Claim {
    key: (UserId, MutationId),
    applied: bool,
    processed: Processed,
    broken: Arc<AtomicBool>,
}

#[async_trait]
impl ProcessedMutationRepository for InMemoryProcessedMutations {
    async fn claim(
        &self,
        user: UserId,
        id: MutationId,
    ) -> Result<Box<dyn MutationClaim>, RepositoryError> {
        Ok(Box::new(Claim {
            key: (user, id),
            applied: self.contains(user, id),
            processed: self.processed.clone(),
            broken: self.broken.clone(),
        }))
    }
}

#[async_trait]
impl MutationClaim for Claim {
    fn was_applied(&self) -> bool {
        self.applied
    }

    async fn record(self: Box<Self>) -> Result<(), RepositoryError> {
        if self.broken.load(Ordering::SeqCst) {
            return Err(RepositoryError("storage is broken".into()));
        }
        self.processed.lock().unwrap().insert(self.key);
        Ok(())
    }
}
