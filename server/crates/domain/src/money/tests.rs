//! Unit and property tests for money.

use super::*;
use proptest::prelude::*;

fn eur(minor: i64) -> Money {
    Money::new(minor, Currency::from_code("EUR").unwrap())
}

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

#[test]
fn displays_with_the_currency_decimals() {
    assert_eq!(eur(123_456).to_string(), "1234.56 EUR");
    assert_eq!(eur(-5).to_string(), "-0.05 EUR");
    assert_eq!(eur(0).to_string(), "0.00 EUR");
    assert_eq!(Money::new(500, currency("JPY")).to_string(), "500 JPY");
    assert_eq!(Money::new(1_005, currency("KWD")).to_string(), "1.005 KWD");
    assert_eq!(
        Money::new(i64::MIN, currency("EUR")).to_string(),
        "-92233720368547758.08 EUR"
    );
}

#[test]
fn rejects_mixed_currencies() {
    let usd = Money::new(100, currency("USD"));
    assert_eq!(
        eur(100).checked_add(usd),
        Err(MoneyError::CurrencyMismatch {
            left: currency("EUR"),
            right: currency("USD"),
        })
    );
    assert!(eur(100).checked_sub(usd).is_err());
}

#[test]
fn reports_overflow_instead_of_wrapping() {
    assert_eq!(eur(i64::MAX).checked_add(eur(1)), Err(MoneyError::Overflow));
    assert_eq!(eur(i64::MIN).checked_sub(eur(1)), Err(MoneyError::Overflow));
    assert_eq!(eur(i64::MIN).checked_neg(), Err(MoneyError::Overflow));
}

#[test]
fn sums_amounts() {
    let eur_currency = currency("EUR");
    assert_eq!(Money::sum(eur_currency, []), Ok(eur(0)));
    assert_eq!(
        Money::sum(eur_currency, [eur(1), eur(2), eur(-4)]),
        Ok(eur(-1))
    );
}

proptest! {
    #[test]
    fn arithmetic_matches_wide_integers(a in any::<i64>(), b in any::<i64>()) {
        let wide_sum = i64::try_from(i128::from(a) + i128::from(b)).ok();
        prop_assert_eq!(eur(a).checked_add(eur(b)).ok().map(Money::minor), wide_sum);
        let wide_difference = i64::try_from(i128::from(a) - i128::from(b)).ok();
        prop_assert_eq!(eur(a).checked_sub(eur(b)).ok().map(Money::minor), wide_difference);
    }
}
