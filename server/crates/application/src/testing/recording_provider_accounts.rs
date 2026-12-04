//! `ProviderAccounts` that records the accounts it deletes.

use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;

use crate::ports::{ProviderAccountError, ProviderAccounts, ProviderIdentity};
use crate::testing::in_memory_group_repository::account_repository::ISSUER;

#[derive(Default)]
pub struct RecordingProviderAccounts {
    deleted: Mutex<Vec<ProviderIdentity>>,
    /// Every deletion fails while set.
    pub unavailable: AtomicBool,
}

impl RecordingProviderAccounts {
    /// The accounts deleted so far.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn deleted(&self) -> Vec<ProviderIdentity> {
        self.deleted.lock().unwrap().clone()
    }
}

#[async_trait]
impl ProviderAccounts for RecordingProviderAccounts {
    fn manages(&self, identity: &ProviderIdentity) -> bool {
        identity.issuer == ISSUER
    }

    async fn delete(&self, identity: &ProviderIdentity) -> Result<(), ProviderAccountError> {
        if self.unavailable.load(Ordering::SeqCst) {
            return Err(ProviderAccountError("unavailable".into()));
        }
        self.deleted.lock().unwrap().push(identity.clone());
        Ok(())
    }
}
