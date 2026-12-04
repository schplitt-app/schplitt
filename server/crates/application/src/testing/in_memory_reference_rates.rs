//! `ReferenceRateRepository` in memory, filled with the ECB's rates of one
//! Friday.

use std::ops::RangeInclusive;
use std::str::FromStr;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{Currency, ReferenceRates};
use rust_decimal::Decimal;

use crate::ports::{ReferenceRateRepository, RepositoryError};

pub struct InMemoryReferenceRates {
    days: Mutex<Vec<ReferenceRates>>,
    /// Every call fails with a storage error while set.
    pub broken: AtomicBool,
}

/// The day of [`friday_rates`]: Friday, 30 October 2026.
///
/// # Panics
///
/// Never; the date is valid.
#[must_use]
pub fn friday() -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 10, 30).unwrap()
}

/// The ECB's rates of [`friday`] for USD (1.1172), GBP (0.8338), CHF
/// (0.9194) and JPY (175.68) per euro.
///
/// # Panics
///
/// Never; the rates are valid.
#[must_use]
pub fn friday_rates() -> ReferenceRates {
    let rate = |code: &str, rate: &str| {
        (
            Currency::from_code(code).unwrap(),
            Decimal::from_str(rate).unwrap(),
        )
    };
    ReferenceRates::new(
        friday(),
        [
            rate("USD", "1.1172"),
            rate("GBP", "0.8338"),
            rate("CHF", "0.9194"),
            rate("JPY", "175.68"),
        ],
    )
    .unwrap()
}

impl InMemoryReferenceRates {
    /// Without any rates.
    #[must_use]
    pub fn empty() -> Self {
        Self {
            days: Mutex::new(Vec::new()),
            broken: AtomicBool::new(false),
        }
    }

    /// The stored rates, by day.
    ///
    /// # Panics
    ///
    /// If a test panicked while holding the lock.
    #[must_use]
    pub fn days(&self) -> Vec<ReferenceRates> {
        let mut days = self.days.lock().unwrap().clone();
        days.sort_by_key(ReferenceRates::day);
        days
    }

    fn check(&self) -> Result<(), RepositoryError> {
        if self.broken.load(Ordering::SeqCst) {
            Err(RepositoryError("broken".into()))
        } else {
            Ok(())
        }
    }
}

impl Default for InMemoryReferenceRates {
    /// With [`friday_rates`].
    fn default() -> Self {
        let rates = Self::empty();
        rates.days.lock().unwrap().push(friday_rates());
        rates
    }
}

#[async_trait]
impl ReferenceRateRepository for InMemoryReferenceRates {
    async fn find(
        &self,
        days: RangeInclusive<NaiveDate>,
        currencies: &[Currency],
    ) -> Result<Option<ReferenceRates>, RepositoryError> {
        self.check()?;
        let stored = self.days.lock().unwrap();
        let Some(found) = stored
            .iter()
            .filter(|rates| days.contains(&rates.day()))
            // Like the database: as many rates as currencies asked for, so
            // no currencies or one asked for twice find nothing.
            .filter(|rates| {
                !currencies.is_empty()
                    && rates
                        .per_euro()
                        .filter(|(currency, _)| currencies.contains(currency))
                        .count()
                        == currencies.len()
            })
            .max_by_key(|rates| rates.day())
        else {
            return Ok(None);
        };
        let limited = found
            .per_euro()
            .filter(|(currency, _)| currencies.contains(currency));
        Ok(Some(ReferenceRates::new(found.day(), limited).unwrap()))
    }

    async fn store(&self, rates: &[ReferenceRates]) -> Result<u64, RepositoryError> {
        self.check()?;
        let mut stored = self.days.lock().unwrap();
        let mut changed = 0;
        for new in rates {
            let old = stored
                .iter()
                .position(|day| day.day() == new.day())
                .map(|index| stored.remove(index));
            let mut merged: Vec<_> = old.iter().flat_map(ReferenceRates::per_euro).collect();
            for (currency, rate) in new.per_euro() {
                if !merged.contains(&(currency, rate)) {
                    changed += 1;
                    merged.retain(|(other, _)| *other != currency);
                    merged.push((currency, rate));
                }
            }
            stored.push(ReferenceRates::new(new.day(), merged).unwrap());
        }
        Ok(changed)
    }
}
