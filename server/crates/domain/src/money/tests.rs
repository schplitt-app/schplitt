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

#[test]
fn parses_decimal_amounts_exactly() {
    let parse = |input: &str, code: &str| Money::parse_decimal(input, currency(code));
    assert_eq!(parse("42.50", "EUR"), Ok(eur(4250)));
    assert_eq!(parse("42.5", "EUR"), Ok(eur(4250)));
    assert_eq!(parse("42", "EUR"), Ok(eur(4200)));
    assert_eq!(parse("0.01", "EUR"), Ok(eur(1)));
    assert_eq!(parse("500", "JPY"), Ok(Money::new(500, currency("JPY"))));
    assert_eq!(
        parse("1.005", "KWD"),
        Ok(Money::new(1_005, currency("KWD")))
    );
}

#[test]
fn refuses_ambiguous_decimal_amounts() {
    let parse = |input: &str| Money::parse_decimal(input, currency("EUR"));
    for input in [
        "", ".", "42.", ".5", "-1", "+1", "1,000", "42,50", "1e3", " 1", "1 000", "1.2.3",
    ] {
        assert_eq!(parse(input), Err(ParseMoneyError::Invalid), "{input:?}");
    }
    assert_eq!(parse("0.001"), Err(ParseMoneyError::TooManyDecimals));
    assert_eq!(
        Money::parse_decimal("1.5", currency("JPY")),
        Err(ParseMoneyError::TooManyDecimals)
    );
    assert_eq!(
        parse("92233720368547758.08"),
        Err(ParseMoneyError::Overflow)
    );
}

proptest! {
    #[test]
    fn decimal_amounts_round_trip(minor in 0..=i64::MAX, code in prop::sample::select(vec!["EUR", "JPY", "KWD"])) {
        let money = Money::new(minor, currency(code));
        let text = money.to_string();
        let number = text.split(' ').next().unwrap();
        prop_assert_eq!(Money::parse_decimal(number, currency(code)), Ok(money));
    }
}
