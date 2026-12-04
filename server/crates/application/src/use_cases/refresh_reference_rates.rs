//! Use case: fetch the ECB's latest reference rates and keep them, so
//! entries without an entered rate can use them (ADR 0003). The server
//! runs it regularly: for the last 90 days at startup and after a failure,
//! else for the latest day.

use std::sync::Arc;

use chrono::NaiveDate;

use crate::ports::{
    FetchRange, ReferenceRateRepository, ReferenceRateSource, RepositoryError, SourceError,
};

pub struct RefreshReferenceRates {
    source: Arc<dyn ReferenceRateSource>,
    rates: Arc<dyn ReferenceRateRepository>,
}

/// What a refresh found.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Refreshed {
    /// How many rates were new or changed.
    pub changed: u64,
    /// The latest day the ECB published rates for.
    pub latest: Option<NaiveDate>,
}

#[derive(Debug, thiserror::Error)]
pub enum RefreshError {
    #[error(transparent)]
    Source(#[from] SourceError),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

impl RefreshReferenceRates {
    #[must_use]
    pub fn new(
        source: Arc<dyn ReferenceRateSource>,
        rates: Arc<dyn ReferenceRateRepository>,
    ) -> Self {
        Self { source, rates }
    }

    /// # Errors
    ///
    /// [`RefreshError::Source`] if the rates cannot be fetched,
    /// [`RefreshError::Storage`] if they cannot be stored.
    pub async fn execute(&self, range: FetchRange) -> Result<Refreshed, RefreshError> {
        let fetched = self.source.fetch(range).await?;
        let changed = self.rates.store(&fetched).await?;
        Ok(Refreshed {
            changed,
            latest: fetched.iter().map(domain::ReferenceRates::day).max(),
        })
    }
}

#[cfg(test)]
mod tests;
