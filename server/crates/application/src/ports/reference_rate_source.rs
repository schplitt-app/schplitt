//! Port: where the ECB's reference rates come from (ADR 0003).

use async_trait::async_trait;
use domain::ReferenceRates;

/// The rates could not be fetched or read.
#[derive(Debug, thiserror::Error)]
#[error("fetching reference rates failed")]
pub struct SourceError(#[source] pub Box<dyn std::error::Error + Send + Sync>);

/// How far back to fetch.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FetchRange {
    /// The rates of the latest day the ECB published.
    LatestDay,
    /// The rates of the last 90 days, to fill gaps.
    Last90Days,
}

#[async_trait]
pub trait ReferenceRateSource: Send + Sync {
    /// The rates in `range`, one entry per day the ECB published.
    ///
    /// # Errors
    ///
    /// [`SourceError`] if the rates cannot be fetched or read.
    async fn fetch(&self, range: FetchRange) -> Result<Vec<ReferenceRates>, SourceError>;
}
