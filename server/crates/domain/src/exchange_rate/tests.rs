//! Unit and property tests for exchange rates and conversion.

use std::str::FromStr;

use proptest::prelude::*;
use rust_decimal::RoundingStrategy;
use uuid::Uuid;

use super::*;
use crate::split::Split;

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

fn rate(from: &str, to: &str, rate: &str) -> ExchangeRate {
    ExchangeRate::new(
        currency(from),
        currency(to),
        Decimal::from_str(rate).unwrap(),
    )
    .unwrap()
}

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn minors(shares: &[Share]) -> Vec<i64> {
    shares.iter().map(|share| share.amount.minor()).collect()
}

#[test]
fn converts_between_currencies_with_different_decimals() {
    let usd_eur = rate("USD", "EUR", "0.9234");
    assert_eq!(
        usd_eur.convert(Money::new(10_000, currency("USD"))),
        Ok(Money::new(9_234, currency("EUR")))
    );

    let jpy_eur = rate("JPY", "EUR", "0.0061");
    assert_eq!(
        jpy_eur.convert(Money::new(1_000, currency("JPY"))),
        Ok(Money::new(610, currency("EUR")))
    );

    let eur_jpy = rate("EUR", "JPY", "163.45");
    assert_eq!(
        eur_jpy.convert(Money::new(1_234, currency("EUR"))),
        Ok(Money::new(2_017, currency("JPY")))
    );

    let eur_kwd = rate("EUR", "KWD", "0.3312");
    assert_eq!(
        eur_kwd.convert(Money::new(1_000, currency("EUR"))),
        Ok(Money::new(3_312, currency("KWD")))
    );
}

#[test]
fn rounds_half_away_from_zero() {
    let half = rate("USD", "EUR", "0.5");
    let usd = |minor| Money::new(minor, currency("USD"));
    assert_eq!(half.convert(usd(1)).unwrap().minor(), 1);
    assert_eq!(half.convert(usd(3)).unwrap().minor(), 2);
    assert_eq!(half.convert(usd(-1)).unwrap().minor(), -1);
    let below_half = rate("USD", "EUR", "0.4999");
    assert_eq!(below_half.convert(usd(1)).unwrap().minor(), 0);
}

#[test]
fn rejects_amounts_in_the_wrong_currency() {
    let usd_eur = rate("USD", "EUR", "0.9234");
    assert!(matches!(
        usd_eur.convert(Money::new(100, currency("GBP"))),
        Err(MoneyError::CurrencyMismatch { .. })
    ));
}

#[test]
fn reports_overflow() {
    let large = rate("USD", "EUR", "9999999999");
    assert_eq!(
        large.convert(Money::new(i64::MAX, currency("USD"))),
        Err(MoneyError::Overflow)
    );
}

#[test]
fn validates_the_rate() {
    let new = |from, to, value: &str| {
        ExchangeRate::new(
            currency(from),
            currency(to),
            Decimal::from_str(value).unwrap(),
        )
    };
    assert_eq!(new("EUR", "EUR", "1"), Err(ExchangeError::SameCurrency));
    assert_eq!(new("USD", "EUR", "0"), Err(ExchangeError::NonPositiveRate));
    assert_eq!(
        new("USD", "EUR", "-1.2"),
        Err(ExchangeError::NonPositiveRate)
    );
    assert_eq!(
        new("USD", "EUR", "0.00000000001"),
        Err(ExchangeError::TooManyDecimals)
    );
    assert_eq!(
        new("USD", "EUR", "10000000000"),
        Err(ExchangeError::RateTooLarge)
    );
    assert!(new("USD", "EUR", "0.12345678900000").is_ok());
    assert!(new("USD", "EUR", "9999999999.9999999999").is_ok());
}

#[test]
fn displays_the_rate() {
    assert_eq!(
        rate("USD", "EUR", "0.92340").to_string(),
        "1 USD = 0.9234 EUR"
    );
}

#[test]
fn converted_shares_add_up_to_the_converted_total() {
    // 100.00 USD split three ways is 33.34 / 33.33 / 33.33. Converted one
    // by one that would be 30.79 + 30.78 + 30.78 = 92.35 EUR, one cent
    // more than the converted total of 92.34 EUR.
    let usd = currency("USD");
    let shares = Split::Equal(vec![member(1), member(2), member(3)])
        .apply(Money::new(10_000, usd))
        .unwrap();
    let usd_eur = rate("USD", "EUR", "0.9234");
    let converted = usd_eur.convert_shares(&shares).unwrap();
    assert_eq!(minors(&converted), [3_078, 3_078, 3_078]);
    assert!(
        converted
            .iter()
            .all(|s| s.amount.currency() == currency("EUR"))
    );

    let usd_jpy = rate("USD", "JPY", "151.5");
    let converted = usd_jpy.convert_shares(&shares).unwrap();
    assert_eq!(minors(&converted).iter().sum::<i64>(), 15_150);
}

#[test]
fn converts_zero_shares_from_small_splits() {
    // 0.02 USD among three is 0.01 / 0.01 / 0.00.
    let shares = Split::Equal(vec![member(1), member(2), member(3)])
        .apply(Money::new(2, currency("USD")))
        .unwrap();
    let usd_eur = rate("USD", "EUR", "0.9234");
    assert_eq!(minors(&usd_eur.convert_shares(&shares).unwrap()), [1, 1, 0]);

    let nothing = [Share {
        member: member(1),
        amount: Money::new(0, currency("USD")),
    }];
    assert_eq!(minors(&usd_eur.convert_shares(&nothing).unwrap()), [0]);
}

#[test]
fn rejects_invalid_shares() {
    let usd_eur = rate("USD", "EUR", "0.9234");
    let usd = |minor| Money::new(minor, currency("USD"));
    let duplicate = [
        Share {
            member: member(1),
            amount: usd(100),
        },
        Share {
            member: member(1),
            amount: usd(100),
        },
    ];
    assert_eq!(
        usd_eur.convert_shares(&duplicate),
        Err(ExchangeError::Split(SplitError::DuplicateMember(member(1))))
    );
    let negative = [Share {
        member: member(1),
        amount: usd(-100),
    }];
    assert_eq!(
        usd_eur.convert_shares(&negative),
        Err(ExchangeError::Split(SplitError::NegativeShare(member(1))))
    );
    let wrong_currency = [Share {
        member: member(1),
        amount: Money::new(100, currency("EUR")),
    }];
    assert!(matches!(
        usd_eur.convert_shares(&wrong_currency),
        Err(ExchangeError::Money(MoneyError::CurrencyMismatch { .. }))
    ));
    assert_eq!(
        usd_eur.convert_shares(&[]),
        Err(ExchangeError::Split(SplitError::NoParticipants))
    );
}

fn currency_pair() -> impl Strategy<Value = (Currency, Currency)> {
    let codes = ["EUR", "USD", "JPY", "KWD", "CHF", "ISK", "BHD"];
    (0..codes.len(), 0..codes.len())
        .prop_filter("different currencies", |(a, b)| a != b)
        .prop_map(move |(a, b)| (currency(codes[a]), currency(codes[b])))
}

proptest! {
    #[test]
    fn convert_matches_decimal_arithmetic(
        // Ranges keep the oracle within the 96-bit mantissa of `Decimal`.
        amount in -100_000_000_000_i64..100_000_000_000,
        mantissa in 1..100_000_000_000_000_i64,
        (from, to) in currency_pair(),
    ) {
        let value = Decimal::new(mantissa, MAX_RATE_DECIMALS);
        let exchange = ExchangeRate::new(from, to, value).unwrap();
        let decimals = i32::from(to.minor_units()) - i32::from(from.minor_units());
        let factor = Decimal::from(10_i64.pow(decimals.unsigned_abs()));
        let exact = Decimal::from(amount) * value;
        let exact = if decimals >= 0 { exact * factor } else { exact / factor };
        let expected =
            exact.round_dp_with_strategy(0, RoundingStrategy::MidpointAwayFromZero);
        let converted = exchange.convert(Money::new(amount, from)).unwrap();
        prop_assert_eq!(Decimal::from(converted.minor()), expected);
    }

    #[test]
    fn converted_shares_always_add_up(
        // Small totals produce zero shares, which must convert as well.
        total in prop_oneof![1..20_i64, 1..1_000_000_000_i64],
        ids in prop::collection::btree_set(any::<u128>(), 1..15),
        mantissa in 1..100_000_000_000_000_i64,
        (from, to) in currency_pair(),
    ) {
        let exchange = ExchangeRate::new(from, to, Decimal::new(mantissa, MAX_RATE_DECIMALS)).unwrap();
        let shares = Split::Equal(ids.into_iter().map(member).collect())
            .apply(Money::new(total, from))
            .unwrap();
        let converted = exchange.convert_shares(&shares).unwrap();
        let expected = exchange.convert(Money::new(total, from)).unwrap();
        prop_assert_eq!(Money::sum(to, converted.iter().map(|s| s.amount)), Ok(expected));
        for (original, share) in shares.iter().zip(&converted) {
            prop_assert_eq!(original.member, share.member);
        }
    }
}

#[test]
fn parses_rates_written_as_plain_decimals() {
    assert_eq!(
        parse_rate("0.9234"),
        Ok(Decimal::from_str("0.9234").unwrap())
    );
    assert_eq!(parse_rate("1.50"), Ok(Decimal::from_str("1.5").unwrap()));
    assert_eq!(parse_rate("170"), Ok(Decimal::from(170)));
    assert_eq!(
        parse_rate("0.0000000001"),
        Ok(Decimal::from_str("0.0000000001").unwrap())
    );
    assert_eq!(
        parse_rate("9999999999.9999999999"),
        Ok(Decimal::from_str("9999999999.9999999999").unwrap())
    );
    for malformed in [
        "", ".5", "1.", "-1", "+1", "1e3", "1,5", " 1", "1 000", "0x10", "1_000",
    ] {
        assert_eq!(
            parse_rate(malformed),
            Err(ExchangeError::Malformed),
            "{malformed:?}"
        );
    }
    assert_eq!(parse_rate("0"), Err(ExchangeError::NonPositiveRate));
    assert_eq!(parse_rate("0.000"), Err(ExchangeError::NonPositiveRate));
    assert_eq!(parse_rate("10000000000"), Err(ExchangeError::RateTooLarge));
    // Refused, not rounded to 1.
    assert_eq!(
        parse_rate("1.00000000000000000000000000001"),
        Err(ExchangeError::TooManyDecimals)
    );
    assert_eq!(
        parse_rate("1.5000000000000"),
        Ok(Decimal::from_str("1.5").unwrap())
    );
}
