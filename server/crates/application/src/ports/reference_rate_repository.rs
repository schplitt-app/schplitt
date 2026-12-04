//! Port: the ECB's reference rates the server has fetched (ADR 0003).

use std::ops::RangeInclusive;

use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{Currency, ReferenceRates};

use crate::ports::RepositoryError;

#[async_trait]
pub trait ReferenceRateRepository: Send + Sync {
    /// The rates of the latest day in `days` that has a rate for each of
    /// `currencies`, limited to those currencies; `None` if no day has.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(
        &self,
        days: RangeInclusive<NaiveDate>,
        currencies: &[Currency],
    ) -> Result<Option<ReferenceRates>, RepositoryError>;

    /// Adds the rates, replacing those of the same day and currency, and
    /// returns how many rates were new or changed.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails; then nothing is stored.
    async fn store(&self, rates: &[ReferenceRates]) -> Result<u64, RepositoryError>;
}
