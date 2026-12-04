//! Unit and property tests for the ECB's reference rates.

use std::str::FromStr;

use proptest::prelude::*;

use super::*;

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

fn decimal(value: &str) -> Decimal {
    Decimal::from_str(value).unwrap()
}

fn day(year: i32, month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(year, month, day).unwrap()
}

/// The rates of Friday, 30 October 2026.
fn friday() -> ReferenceRates {
    ReferenceRates::new(
        day(2026, 10, 30),
        [
            (currency("USD"), decimal("1.1172")),
            (currency("GBP"), decimal("0.83380")),
            (currency("JPY"), decimal("175.68")),
            (currency("IDR"), decimal("20275.17")),
        ],
    )
    .unwrap()
}

#[test]
fn converts_from_and_into_the_euro() {
    let rates = friday();
    assert_eq!(
        rates.rate(currency("EUR"), currency("USD")),
        Some(decimal("1.1172"))
    );
    // 1 / 1.1172 = 0.89509488...
    assert_eq!(
        rates.rate(currency("USD"), currency("EUR")),
        Some(decimal("0.8950948801"))
    );
}

#[test]
fn crosses_other_currencies_through_the_euro() {
    // 0.8338 / 1.1172 = 0.74633011...
    assert_eq!(
        friday().rate(currency("USD"), currency("GBP")),
        Some(decimal("0.7463301110"))
    );
    // 175.68 / 0.8338 = 210.69800911...
    assert_eq!(
        friday().rate(currency("GBP"), currency("JPY")),
        Some(decimal("210.6980091149"))
    );
}

#[test]
fn rounds_half_away_from_zero_to_ten_decimals() {
    let rates = ReferenceRates::new(
        day(2026, 10, 30),
        [
            (currency("USD"), decimal("2")),
            (currency("GBP"), decimal("3")),
            (currency("CHF"), decimal("1.5")),
            (currency("JPY"), decimal("0.0000000001")),
        ],
    )
    .unwrap();
    // 1 / 3 rounds down, 1 / 1.5 up; 0.00000000005 lies halfway.
    assert_eq!(
        rates.rate(currency("GBP"), currency("EUR")),
        Some(decimal("0.3333333333"))
    );
    assert_eq!(
        rates.rate(currency("CHF"), currency("EUR")),
        Some(decimal("0.6666666667"))
    );
    assert_eq!(
        rates.rate(currency("USD"), currency("JPY")),
        Some(decimal("0.0000000001"))
    );
    // Exact quotients keep no trailing zeros.
    assert_eq!(
        rates.rate(currency("USD"), currency("EUR")),
        Some(decimal("0.5"))
    );
    assert_eq!(
        rates.rate(currency("GBP"), currency("CHF")),
        Some(decimal("0.5"))
    );
}

#[test]
fn has_no_rate_for_currencies_the_ecb_does_not_quote() {
    assert_eq!(friday().rate(currency("VND"), currency("EUR")), None);
    assert_eq!(friday().rate(currency("USD"), currency("VND")), None);
}

#[test]
fn has_no_rate_between_a_currency_and_itself() {
    assert_eq!(friday().rate(currency("USD"), currency("USD")), None);
    assert_eq!(friday().rate(currency("EUR"), currency("EUR")), None);
}

#[test]
fn has_no_rate_that_rounds_to_zero() {
    let rates = ReferenceRates::new(
        day(2026, 10, 30),
        [
            (currency("IDR"), decimal("9999999999")),
            (currency("GBP"), decimal("0.1")),
        ],
    )
    .unwrap();
    // 0.1 / 9999999999 = 0.00000000001
    assert_eq!(rates.rate(currency("IDR"), currency("GBP")), None);
}

#[test]
fn refuses_rates_out_of_range_and_the_euro_itself() {
    let refused = |code: &str, rate: &str| {
        ReferenceRates::new(day(2026, 10, 30), [(currency(code), decimal(rate))]).unwrap_err()
    };
    assert_eq!(refused("EUR", "1"), ExchangeError::SameCurrency);
    assert_eq!(refused("USD", "0"), ExchangeError::NonPositiveRate);
    assert_eq!(refused("USD", "-1.1"), ExchangeError::NonPositiveRate);
    assert_eq!(
        refused("USD", "1.12345678901"),
        ExchangeError::TooManyDecimals
    );
    assert_eq!(refused("USD", "10000000000"), ExchangeError::RateTooLarge);
}

#[test]
fn keeps_the_last_rate_of_a_currency_given_twice() {
    let rates = ReferenceRates::new(
        day(2026, 10, 30),
        [
            (currency("USD"), decimal("1.1")),
            (currency("USD"), decimal("1.1172")),
        ],
    )
    .unwrap();
    assert_eq!(
        rates.per_euro().collect::<Vec<_>>(),
        [(currency("USD"), decimal("1.1172"))]
    );
}

#[test]
fn lists_its_rates_sorted_by_currency() {
    let codes: Vec<_> = friday().per_euro().map(|(c, _)| c.code()).collect();
    assert_eq!(codes, ["GBP", "IDR", "JPY", "USD"]);
    assert_eq!(friday().day(), day(2026, 10, 30));
}

#[test]
fn an_entry_uses_the_rates_of_its_day_and_the_six_before() {
    let sunday = day(2026, 11, 1);
    assert_eq!(ReferenceRates::days_for(sunday), day(2026, 10, 26)..=sunday);
    let first = NaiveDate::MIN;
    assert_eq!(ReferenceRates::days_for(first), first..=first);
}

#[test]
fn a_conversion_needs_the_rates_of_both_currencies_but_the_euro() {
    let (eur, usd, gbp) = (currency("EUR"), currency("USD"), currency("GBP"));
    assert_eq!(ReferenceRates::needed_for(usd, eur), [usd]);
    assert_eq!(ReferenceRates::needed_for(eur, gbp), [gbp]);
    assert_eq!(ReferenceRates::needed_for(usd, gbp), [usd, gbp]);
}

/// A rate per euro as the ECB writes them: up to six significant digits.
fn per_euro() -> impl Strategy<Value = Decimal> {
    (1_i64..1_000_000, 0_u32..=6).prop_map(|(mantissa, scale)| Decimal::new(mantissa, scale))
}

proptest! {
    #[test]
    fn a_crossed_rate_is_the_quotient_within_rounding(usd in per_euro(), gbp in per_euro()) {
        let rates = ReferenceRates::new(
            day(2026, 10, 30),
            [(currency("USD"), usd), (currency("GBP"), gbp)],
        )
        .unwrap();
        let exact = gbp / usd;
        match rates.rate(currency("USD"), currency("GBP")) {
            Some(rate) => {
                prop_assert!(rate.scale() <= MAX_RATE_DECIMALS);
                prop_assert!((rate - exact).abs() <= Decimal::new(5, 11));
            }
            // Only a rate too small for 10 decimal places or too large
            // for an exchange rate is missing.
            None => prop_assert!(
                exact < Decimal::new(5, 11) || exact >= Decimal::from(10_000_000_000_i64)
            ),
        }
    }

    #[test]
    fn crossing_through_the_euro_matches_the_direct_rate(usd in per_euro()) {
        let rates = ReferenceRates::new(day(2026, 10, 30), [(currency("USD"), usd)]).unwrap();
        prop_assert_eq!(rates.rate(currency("EUR"), currency("USD")), Some(usd.normalize()));
    }
}
