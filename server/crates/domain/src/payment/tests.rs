//! Unit tests for payments.

use std::str::FromStr;

use rust_decimal::Decimal;

use super::*;
use crate::entry::{MAX_AMOUNT, RateSource};

fn member(n: u128) -> MemberId {
    MemberId::from_uuid(Uuid::from_u128(n))
}

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

/// Bob (2) pays Alice (1) 30 €.
fn transfer() -> PaymentDetails {
    PaymentDetails {
        from: member(2),
        to: member(1),
        amount: Money::new(3_000, currency("EUR")),
        rate: None,
        paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
        note: None,
    }
}

#[test]
fn payments_in_the_base_currency_keep_their_amount() {
    assert_eq!(
        transfer().base_amount(currency("EUR")),
        Ok(Money::new(3_000, currency("EUR")))
    );
    assert_eq!(transfer().members(), [member(1), member(2)]);
}

#[test]
fn foreign_payments_are_converted() {
    let francs = PaymentDetails {
        amount: Money::new(10_000, currency("CHF")),
        rate: Some(RateSnapshot {
            value: Decimal::from_str("1.0712").unwrap(),
            source: RateSource::Manual,
        }),
        ..transfer()
    };
    assert_eq!(
        francs.base_amount(currency("EUR")),
        Ok(Money::new(10_712, currency("EUR")))
    );
    let without_rate = PaymentDetails {
        rate: None,
        ..francs
    };
    assert_eq!(
        without_rate.base_amount(currency("EUR")),
        Err(EntryError::RateRequired)
    );
}

#[test]
fn nobody_pays_themselves_or_nothing() {
    let to_self = PaymentDetails {
        to: member(2),
        ..transfer()
    };
    assert_eq!(
        to_self.base_amount(currency("EUR")),
        Err(EntryError::SameMember)
    );
    for minor in [0, MAX_AMOUNT + 1] {
        let payment = PaymentDetails {
            amount: Money::new(minor, currency("EUR")),
            ..transfer()
        };
        assert_eq!(
            payment.base_amount(currency("EUR")),
            Err(EntryError::InvalidAmount)
        );
    }
}

#[test]
fn a_payment_that_rounds_to_nothing_settles_nothing() {
    let yen = PaymentDetails {
        amount: Money::new(1, currency("JPY")),
        rate: Some(RateSnapshot {
            value: Decimal::from_str("0.004").unwrap(),
            source: RateSource::Manual,
        }),
        ..transfer()
    };
    assert_eq!(
        yen.base_amount(currency("EUR")),
        Err(EntryError::InvalidAmount)
    );
}

proptest::proptest! {
    /// Converted payments are positive and within the limit, or refused.
    #[test]
    fn converted_payments_stay_positive_and_limited(
        amount in 1_i64..=MAX_AMOUNT,
        mantissa in 1_i64..100_000_000_000,
        scale in 0_u32..=10,
    ) {
        let payment = PaymentDetails {
            amount: Money::new(amount, currency("USD")),
            rate: Some(RateSnapshot {
                value: Decimal::new(mantissa, scale),
                source: RateSource::Manual,
            }),
            ..transfer()
        };
        match payment.base_amount(currency("EUR")) {
            Ok(base) => {
                proptest::prop_assert!(base.is_positive());
                proptest::prop_assert!(base.minor() <= MAX_AMOUNT);
                proptest::prop_assert_eq!(base.currency(), currency("EUR"));
            }
            Err(error) => proptest::prop_assert!(
                matches!(error, EntryError::InvalidAmount | EntryError::InvalidRate(_)),
                "unexpected {error:?}"
            ),
        }
    }
}
