//! The European Central Bank's euro reference rates (ADR 0003): the rate an
//! expense or payment in a foreign currency gets when nobody enters one.
//!
//! The ECB publishes, on working days, how many units of about 30
//! currencies one euro buys. A rate between two other currencies is
//! crossed through the euro.

use std::collections::BTreeMap;
use std::ops::RangeInclusive;

use chrono::{Days, NaiveDate};
use rust_decimal::{Decimal, RoundingStrategy};

use crate::currency::Currency;
use crate::exchange_rate::{ExchangeError, ExchangeRate, MAX_RATE_DECIMALS};

/// How many days the rates of one day stay in use: the ECB publishes none
/// on weekends and holidays, which last up to four days around Easter.
const DAYS_IN_USE: u64 = 7;

/// The reference rates the ECB published for one day.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReferenceRates {
    day: NaiveDate,
    /// Units of each currency one euro buys; never contains the euro.
    per_euro: BTreeMap<Currency, Decimal>,
}

impl ReferenceRates {
    /// The rates of `day`, given as units of each currency per euro. A
    /// currency given twice keeps its last rate.
    ///
    /// # Errors
    ///
    /// As for [`ExchangeRate::new`] from the euro: the euro itself is
    /// [`ExchangeError::SameCurrency`], and every rate must be positive,
    /// below 10¹⁰ and have at most 10 decimal places.
    pub fn new(
        day: NaiveDate,
        per_euro: impl IntoIterator<Item = (Currency, Decimal)>,
    ) -> Result<Self, ExchangeError> {
        let per_euro = per_euro
            .into_iter()
            .map(|(currency, rate)| {
                ExchangeRate::new(euro(), currency, rate).map(|rate| (currency, rate.rate()))
            })
            .collect::<Result<_, _>>()?;
        Ok(Self { day, per_euro })
    }

    /// The day the ECB published these rates for.
    #[must_use]
    pub const fn day(&self) -> NaiveDate {
        self.day
    }

    /// Units of each currency one euro buys, sorted by currency.
    pub fn per_euro(&self) -> impl Iterator<Item = (Currency, Decimal)> + '_ {
        self.per_euro
            .iter()
            .map(|(&currency, &rate)| (currency, rate))
    }

    /// How many units of `to` one unit of `from` is worth, crossed through
    /// the euro and rounded half away from zero to 10 decimal places.
    /// `None` if the ECB has no rate for one of them, or the rate is out
    /// of the range [`ExchangeRate::new`] accepts.
    #[must_use]
    pub fn rate(&self, from: Currency, to: Currency) -> Option<Decimal> {
        let per_euro = |currency: Currency| {
            if currency == euro() {
                Some(Decimal::ONE)
            } else {
                self.per_euro.get(&currency).copied()
            }
        };
        let rate = per_euro(to)?
            .checked_div(per_euro(from)?)?
            .round_dp_with_strategy(MAX_RATE_DECIMALS, RoundingStrategy::MidpointAwayFromZero);
        ExchangeRate::new(from, to, rate)
            .ok()
            .map(ExchangeRate::rate)
    }

    /// The days whose rates apply to an entry on `day`: that day and the
    /// six before it. The latest of them that has rates counts, so an
    /// entry on a weekend gets Friday's rates.
    #[must_use]
    pub fn days_for(day: NaiveDate) -> RangeInclusive<NaiveDate> {
        let first = day
            .checked_sub_days(Days::new(DAYS_IN_USE - 1))
            .unwrap_or(NaiveDate::MIN);
        first..=day
    }

    /// The currencies whose rates a conversion between `from` and `to`
    /// needs: both, except the euro.
    #[must_use]
    pub fn needed_for(from: Currency, to: Currency) -> Vec<Currency> {
        [from, to]
            .into_iter()
            .filter(|&currency| currency != euro())
            .collect()
    }
}

fn euro() -> Currency {
    Currency::from_code("EUR").expect("EUR is in the currency table")
}

#[cfg(test)]
mod tests;
