//! Unit and property tests for expenses.

use std::str::FromStr;

use proptest::prelude::*;

use rust_decimal::Decimal;

use super::*;
use crate::entry::RateSource;
use crate::split::SplitError;

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

fn eur(minor: i64) -> Money {
    Money::new(minor, currency("EUR"))
}

fn manual(rate: &str) -> RateSnapshot {
    RateSnapshot {
        value: Decimal::from_str(rate).unwrap(),
        source: RateSource::Manual,
    }
}

/// 90 € for dinner, paid by member 1 and split equally among 3, 1 and 2.
fn dinner() -> ExpenseDetails {
    ExpenseDetails {
        title: ExpenseTitle::parse("Dinner").unwrap(),
        category: None,
        spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
        amount: eur(9_000),
        rate: None,
        payers: Payers::one(member(1), eur(9_000)).unwrap(),
        split: Split::Equal(vec![member(3), member(1), member(2)]),
        note: None,
    }
}

fn minors(shares: &[ExpenseShare]) -> Vec<(i64, i64)> {
    shares
        .iter()
        .map(|share| (share.amount.minor(), share.base_amount.minor()))
        .collect()
}

#[test]
fn shares_in_the_base_currency_are_ordered_by_member() {
    let mut details = dinner();
    details.amount = eur(100);
    details.payers = Payers::one(member(1), eur(100)).unwrap();
    let amounts = details.amounts(currency("EUR")).unwrap();
    assert_eq!(amounts.base_amount, eur(100));
    assert_eq!(
        amounts
            .shares
            .iter()
            .map(|share| share.member)
            .collect::<Vec<_>>(),
        [member(1), member(2), member(3)]
    );
    assert_eq!(minors(&amounts.shares), [(34, 34), (33, 33), (33, 33)]);
}

#[test]
fn foreign_currencies_convert_the_total_once() {
    let details = ExpenseDetails {
        amount: Money::new(10_000, currency("USD")),
        rate: Some(manual("0.9234")),
        payers: Payers::new([(member(1), 6_000), (member(2), 4_000)]).unwrap(),
        ..dinner()
    };
    let amounts = details.amounts(currency("EUR")).unwrap();
    assert_eq!(amounts.base_amount, eur(9_234));
    assert_eq!(minors(&amounts.payers), [(6_000, 5_540), (4_000, 3_694)]);
    assert_eq!(
        minors(&amounts.shares),
        [(3_334, 3_078), (3_333, 3_078), (3_333, 3_078)]
    );
    assert!(
        amounts
            .shares
            .iter()
            .all(|share| share.amount.currency() == currency("USD")
                && share.base_amount.currency() == currency("EUR"))
    );
}

#[test]
fn a_rate_is_needed_for_foreign_currencies_only() {
    let foreign = ExpenseDetails {
        amount: Money::new(10_000, currency("USD")),
        ..dinner()
    };
    assert_eq!(
        foreign.amounts(currency("EUR")),
        Err(EntryError::RateRequired)
    );
    let needless = ExpenseDetails {
        rate: Some(manual("1")),
        ..dinner()
    };
    assert_eq!(
        needless.amounts(currency("EUR")),
        Err(EntryError::RateNotAllowed)
    );
    let too_precise = ExpenseDetails {
        rate: Some(manual("0.12345678901")),
        ..foreign
    };
    assert_eq!(
        too_precise.amounts(currency("EUR")),
        Err(EntryError::InvalidRate(ExchangeError::TooManyDecimals))
    );
}

#[test]
fn amounts_are_positive_and_limited() {
    for minor in [0, -1, crate::entry::MAX_AMOUNT + 1] {
        let details = ExpenseDetails {
            amount: eur(minor),
            payers: Payers::new([(member(1), 1)]).unwrap(),
            ..dinner()
        };
        assert_eq!(
            details.amounts(currency("EUR")),
            Err(EntryError::InvalidAmount)
        );
    }
    let largest = ExpenseDetails {
        amount: eur(crate::entry::MAX_AMOUNT),
        payers: Payers::one(member(1), eur(crate::entry::MAX_AMOUNT)).unwrap(),
        ..dinner()
    };
    assert!(largest.amounts(currency("EUR")).is_ok());
}

#[test]
fn the_converted_amount_is_limited_too() {
    let yen = ExpenseDetails {
        amount: eur(crate::entry::MAX_AMOUNT),
        payers: Payers::one(member(1), eur(crate::entry::MAX_AMOUNT)).unwrap(),
        rate: Some(manual("170")),
        ..dinner()
    };
    assert_eq!(yen.amounts(currency("JPY")), Err(EntryError::InvalidAmount));
    // Far beyond i64: the conversion itself overflows.
    let overflow = ExpenseDetails {
        rate: Some(manual("9999999999")),
        ..yen
    };
    assert_eq!(
        overflow.amounts(currency("KWD")),
        Err(EntryError::InvalidAmount)
    );
}

#[test]
fn a_tiny_foreign_amount_may_round_to_nothing() {
    let details = ExpenseDetails {
        amount: Money::new(1, currency("JPY")),
        rate: Some(manual("0.004")),
        payers: Payers::new([(member(1), 1)]).unwrap(),
        split: Split::Equal(vec![member(1)]),
        ..dinner()
    };
    let amounts = details.amounts(currency("EUR")).unwrap();
    assert_eq!(amounts.base_amount, eur(0));
    assert_eq!(minors(&amounts.payers), [(1, 0)]);
}

#[test]
fn splits_that_do_not_fit_are_refused() {
    let details = ExpenseDetails {
        split: Split::Exact(vec![(member(1), 5_000), (member(2), 3_000)]),
        ..dinner()
    };
    assert_eq!(
        details.amounts(currency("EUR")),
        Err(EntryError::InvalidSplit(SplitError::ExactSum {
            expected: 9_000,
            actual: 8_000
        }))
    );
}

#[test]
fn payers_add_up_to_the_amount() {
    let details = ExpenseDetails {
        payers: Payers::new([(member(1), 5_000), (member(2), 3_000)]).unwrap(),
        ..dinner()
    };
    assert_eq!(
        details.amounts(currency("EUR")),
        Err(EntryError::InvalidPayers(PayersError::Sum {
            expected: 9_000,
            actual: 8_000
        }))
    );
}

#[test]
fn payers_are_unique_positive_and_ordered() {
    assert_eq!(Payers::new([]), Err(PayersError::NoPayers));
    assert_eq!(
        Payers::new([(member(2), 1), (member(2), 1)]),
        Err(PayersError::DuplicateMember(member(2)))
    );
    assert_eq!(
        Payers::new([(member(1), 1), (member(2), 0)]),
        Err(PayersError::NonPositiveAmount(member(2)))
    );
    let payers = Payers::new([(member(2), 1), (member(1), 2)]).unwrap();
    assert_eq!(payers.amounts(), [(member(1), 2), (member(2), 1)]);
    assert!(payers.contains(member(2)));
    assert!(!payers.contains(member(3)));
}

#[test]
fn members_are_the_payers_and_the_participants() {
    let details = ExpenseDetails {
        payers: Payers::new([(member(4), 4_000), (member(2), 5_000)]).unwrap(),
        ..dinner()
    };
    assert_eq!(
        details.members(),
        [member(1), member(2), member(3), member(4)]
    );
    assert_eq!(dinner().members(), [member(1), member(2), member(3)]);
}

#[test]
fn titles_follow_the_rules_of_names() {
    assert_eq!(ExpenseTitle::parse("  Dinner ").unwrap().as_str(), "Dinner");
    assert_eq!(ExpenseTitle::parse(" "), Err(NameError::Empty));
    let longest = "ä".repeat(MAX_TITLE_CHARS);
    assert!(ExpenseTitle::parse(&longest).is_ok());
    assert_eq!(
        ExpenseTitle::parse(&format!("{longest}ä")),
        Err(NameError::TooLong {
            max: MAX_TITLE_CHARS
        })
    );
    assert_eq!(
        ExpenseTitle::parse("Din\u{202E}ner"),
        Err(NameError::InvisibleCharacters)
    );
}

proptest! {
    /// Whatever the split and rate, the shares add up to the amount, and
    /// their converted values to the converted amount.
    #[test]
    fn shares_add_up_in_both_currencies(
        amount in 1_i64..=1_000_000_000,
        weights in prop::collection::vec(1_u32..1_000, 1..12),
        payer_weights in prop::collection::vec(1_u32..1_000, 1..5),
        mantissa in 1_i64..100_000_000_000,
        scale in 0_u32..=10,
    ) {
        let split = Split::Shares(
            weights
                .iter()
                .enumerate()
                .map(|(n, &weight)| (member(n as u128 + 1), weight))
                .collect(),
        );
        // Payers that add up: a share split of the amount, where every
        // part is positive.
        let paid = Split::Shares(
            payer_weights
                .iter()
                .enumerate()
                .map(|(n, &weight)| (member(n as u128 + 1), weight))
                .collect(),
        )
        .apply(Money::new(amount, currency("USD")))
        .unwrap();
        prop_assume!(paid.iter().all(|share| share.amount.is_positive()));
        let details = ExpenseDetails {
            amount: Money::new(amount, currency("USD")),
            rate: Some(RateSnapshot {
                value: Decimal::new(mantissa, scale),
                source: RateSource::Manual,
            }),
            payers: Payers::new(paid.iter().map(|share| (share.member, share.amount.minor())))
                .unwrap(),
            split,
            ..dinner()
        };
        match details.amounts(currency("EUR")) {
            Ok(amounts) => {
                let total: i64 = amounts.shares.iter().map(|s| s.amount.minor()).sum();
                let base: i64 = amounts.shares.iter().map(|s| s.base_amount.minor()).sum();
                prop_assert_eq!(total, amount);
                prop_assert_eq!(base, amounts.base_amount.minor());
                let paid: i64 = amounts.payers.iter().map(|s| s.amount.minor()).sum();
                let base_paid: i64 = amounts.payers.iter().map(|s| s.base_amount.minor()).sum();
                prop_assert_eq!(paid, amount);
                prop_assert_eq!(base_paid, amounts.base_amount.minor());
                prop_assert!(amounts.base_amount.minor() <= crate::entry::MAX_AMOUNT);
                prop_assert!(amounts.shares.windows(2).all(|w| w[0].member < w[1].member));
            }
            Err(error) => prop_assert!(
                matches!(error, EntryError::InvalidAmount | EntryError::InvalidRate(_)),
                "unexpected {error:?}"
            ),
        }
    }
}
