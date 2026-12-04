//! Use case: remove the files of deleted receipts, and of the receipts of
//! deleted expenses and groups (ADR 0006). A job runs it regularly.

use std::sync::Arc;

use crate::ports::{ReceiptRepository, ReceiptStorage, RepositoryError};

/// How many receipts one round looks at.
const BATCH: usize = 100;

pub struct PurgeReceipts {
    receipts: Arc<dyn ReceiptRepository>,
    storage: Arc<dyn ReceiptStorage>,
}

impl PurgeReceipts {
    #[must_use]
    pub fn new(receipts: Arc<dyn ReceiptRepository>, storage: Arc<dyn ReceiptStorage>) -> Self {
        Self { receipts, storage }
    }

    /// Removes every file to remove; returns how many. A file the storage
    /// refuses to remove is logged and tried again next time, so it never
    /// holds up the others.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the database fails; files removed before
    /// stay removed.
    pub async fn execute(&self) -> Result<usize, RepositoryError> {
        let mut removed = 0;
        let mut after = None;
        loop {
            let batch = self.receipts.to_purge(after, BATCH).await?;
            let Some((last, _)) = batch.last() else {
                return Ok(removed);
            };
            after = Some(*last);
            for (id, key) in batch {
                if let Err(error) = self.storage.delete(&key).await {
                    tracing::warn!(error = ?error, receipt = %id, "cannot remove a receipt's file");
                    continue;
                }
                self.receipts.purged(id).await?;
                removed += 1;
            }
        }
    }
}

#[cfg(test)]
mod tests;
