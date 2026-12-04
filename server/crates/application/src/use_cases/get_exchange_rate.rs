//! Use case: the ECB reference rate between two currencies for a day,
//! which an expense or payment gets when nobody enters a rate (ADR 0003).

use std::sync::Arc;

use chrono::NaiveDate;
use domain::{Currency, RateSnapshot, RateSource, ReferenceRates};
use rust_decimal::Decimal;

use crate::ports::{ReferenceRateRepository, RepositoryError};

/// A rate crossed from the ECB's reference rates.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ReferenceRate {
    /// How many units of the target currency one unit of the source
    /// currency is worth.
    pub rate: Decimal,
    /// The day the ECB published the rates for; up to six days before
    /// the day asked for.
    pub published_on: NaiveDate,
}

pub struct GetExchangeRate {
    rates: Arc<dyn ReferenceRateRepository>,
}

impl GetExchangeRate {
    #[must_use]
    pub fn new(rates: Arc<dyn ReferenceRateRepository>) -> Self {
        Self { rates }
    }

    /// The rate an entry on `day` in `from` would get in a group with the
    /// base currency `to`; `None` if the server has none.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn execute(
        &self,
        from: Currency,
        to: Currency,
        day: NaiveDate,
    ) -> Result<Option<ReferenceRate>, RepositoryError> {
        reference_rate(self.rates.as_ref(), from, to, day).await
    }
}

async fn reference_rate(
    rates: &dyn ReferenceRateRepository,
    from: Currency,
    to: Currency,
    day: NaiveDate,
) -> Result<Option<ReferenceRate>, RepositoryError> {
    let needed = ReferenceRates::needed_for(from, to);
    if needed.is_empty() {
        return Ok(None);
    }
    let found = rates.find(ReferenceRates::days_for(day), &needed).await?;
    Ok(found.and_then(|found| {
        found.rate(from, to).map(|rate| ReferenceRate {
            rate,
            published_on: found.day(),
        })
    }))
}

/// The rate an entry in `currency` on `day` is saved with: the one a
/// client `sent`, else the ECB's if `currency` is not the group's `base`
/// and the server has one. Without either the domain refuses an entry in
/// a foreign currency. A changed entry passes its `previous` rate,
/// currency and day; see [`RateSnapshot::keeping_source`].
pub(crate) async fn rate_to_store(
    rates: &dyn ReferenceRateRepository,
    sent: Option<RateSnapshot>,
    currency: Currency,
    day: NaiveDate,
    base: Currency,
    previous: Option<(RateSnapshot, Currency, NaiveDate)>,
) -> Result<Option<RateSnapshot>, RepositoryError> {
    let entered = sent.and_then(|rate| rate.keeping_source(currency, day, previous));
    if entered.is_some() || currency == base {
        return Ok(entered);
    }
    Ok(reference_rate(rates, currency, base, day)
        .await?
        .map(|found| RateSnapshot {
            value: found.rate,
            source: RateSource::Ecb,
        }))
}

#[cfg(test)]
mod tests;
