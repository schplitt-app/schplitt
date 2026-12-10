//! Use case: remove receipt files no receipt has (ADR 0006). An upload
//! stores the file before its receipt; when storing the receipt fails,
//! the file stays, because the same upload sent at the same time may own
//! it. A job runs this daily.

use std::collections::HashSet;
use std::sync::Arc;
use std::time::Duration;

use crate::ports::{ReceiptRepository, ReceiptStorage, RepositoryError};
use crate::use_cases::add_receipt::{RECEIPT_FOLDER, file_of_thumbnail};

/// Files younger than this may still get their receipt: an upload in
/// progress has stored the file but not yet the receipt.
const MIN_AGE: Duration = Duration::from_hours(24);

/// How many keys one query looks up.
const BATCH: usize = 500;

pub struct SweepReceiptFiles {
    receipts: Arc<dyn ReceiptRepository>,
    storage: Arc<dyn ReceiptStorage>,
}

impl SweepReceiptFiles {
    #[must_use]
    pub fn new(receipts: Arc<dyn ReceiptRepository>, storage: Arc<dyn ReceiptStorage>) -> Self {
        Self { receipts, storage }
    }

    /// Removes every file older than a day that belongs to no receipt;
    /// returns how many. A file the storage refuses to remove is logged
    /// and tried again next time.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if listing the files or the database fails;
    /// files removed before stay removed.
    pub async fn execute(&self) -> Result<usize, RepositoryError> {
        let keys = self.storage.written_before(RECEIPT_FOLDER, MIN_AGE).await?;
        let mut removed = 0;
        for batch in keys.chunks(BATCH) {
            // A thumbnail belongs to the receipt that has its file.
            let files: Vec<String> = batch
                .iter()
                .map(|key| file_of_thumbnail(key).unwrap_or(key).to_owned())
                .collect();
            let known: HashSet<String> = self
                .receipts
                .known_keys(&files)
                .await?
                .into_iter()
                .collect();
            for (key, _) in batch
                .iter()
                .zip(&files)
                .filter(|(_, file)| !known.contains(*file))
            {
                if let Err(error) = self.storage.delete(key).await {
                    tracing::warn!(error = ?error, "cannot remove a file no receipt has");
                    continue;
                }
                removed += 1;
            }
        }
        Ok(removed)
    }
}

#[cfg(test)]
mod tests;
