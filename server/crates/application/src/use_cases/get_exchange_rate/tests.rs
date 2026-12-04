//! Unit tests for looking up the ECB's rates.

use std::str::FromStr;
use std::sync::atomic::Ordering;

use super::*;
use crate::testing::{InMemoryReferenceRates, friday};

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

fn day(month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, month, day).unwrap()
}

fn get() -> (GetExchangeRate, Arc<InMemoryReferenceRates>) {
    let rates = Arc::new(InMemoryReferenceRates::default());
    (GetExchangeRate::new(rates.clone()), rates)
}

#[tokio::test]
async fn finds_the_latest_rate_of_the_six_days_before() {
    let (get, _) = get();
    for asked in [day(10, 30), day(11, 1), day(11, 5)] {
        let found = get
            .execute(currency("USD"), currency("EUR"), asked)
            .await
            .unwrap();
        assert_eq!(
            found,
            Some(ReferenceRate {
                rate: Decimal::from_str("0.8950948801").unwrap(),
                published_on: friday(),
            })
        );
    }
}

#[tokio::test]
async fn crosses_rates_into_other_base_currencies() {
    let (get, _) = get();
    let found = get
        .execute(currency("GBP"), currency("USD"), day(11, 1))
        .await
        .unwrap()
        .unwrap();
    // 1.1172 / 0.8338
    assert_eq!(found.rate, Decimal::from_str("1.3398896618").unwrap());
}

#[tokio::test]
async fn has_none_too_long_after_or_before_the_rates() {
    let (get, _) = get();
    for asked in [day(10, 29), day(11, 6)] {
        let found = get
            .execute(currency("USD"), currency("EUR"), asked)
            .await
            .unwrap();
        assert_eq!(found, None);
    }
}

#[tokio::test]
async fn has_none_for_currencies_the_ecb_does_not_quote_or_the_same_one() {
    let (get, _) = get();
    for (from, to) in [
        ("VND", "EUR"),
        ("USD", "VND"),
        ("EUR", "EUR"),
        ("USD", "USD"),
    ] {
        let found = get
            .execute(currency(from), currency(to), day(11, 1))
            .await
            .unwrap();
        assert_eq!(found, None, "{from} to {to}");
    }
}

#[tokio::test]
async fn reports_storage_errors() {
    let (get, rates) = get();
    rates.broken.store(true, Ordering::SeqCst);
    let result = get
        .execute(currency("USD"), currency("EUR"), day(11, 1))
        .await;
    assert!(result.is_err());
}

#[tokio::test]
async fn an_entry_keeps_its_entered_rate_or_one_in_the_base_currency_none() {
    let rates = InMemoryReferenceRates::default();
    let entered = RateSnapshot {
        value: Decimal::from_str("0.9").unwrap(),
        source: RateSource::Manual,
    };
    let (usd, eur) = (currency("USD"), currency("EUR"));
    let kept = rate_to_store(&rates, Some(entered), usd, day(11, 1), eur, None).await;
    assert_eq!(kept.unwrap(), Some(entered));
    let base = rate_to_store(&rates, None, eur, day(11, 1), eur, None).await;
    assert_eq!(base.unwrap(), None);
    let reference = rate_to_store(&rates, None, usd, day(11, 1), eur, None).await;
    assert_eq!(
        reference.unwrap().map(|rate| rate.source),
        Some(RateSource::Ecb)
    );
}
