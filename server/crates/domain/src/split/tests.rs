//! Unit and property tests for splitting amounts.

use std::collections::BTreeMap;

use proptest::prelude::*;
use uuid::Uuid;

use super::*;
use crate::currency::Currency;

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn eur(minor: i64) -> Money {
    Money::new(minor, Currency::from_code("EUR").unwrap())
}

fn minors(shares: &[Share]) -> Vec<i64> {
    shares.iter().map(|share| share.amount.minor()).collect()
}

#[test]
fn equal_split_gives_leftover_cents_to_lower_ids() {
    let split = Split::Equal(vec![member(3), member(1), member(2)]);
    let shares = split.apply(eur(100)).unwrap();
    assert_eq!(minors(&shares), [33, 34, 33]);
    assert_eq!(shares[1].member, member(1));
}

#[test]
fn equal_split_without_decimals() {
    let jpy = Currency::from_code("JPY").unwrap();
    let split = Split::Equal(vec![member(1), member(2), member(3)]);
    let shares = split.apply(Money::new(1_000, jpy)).unwrap();
    assert_eq!(minors(&shares), [334, 333, 333]);
    assert!(shares.iter().all(|share| share.amount.currency() == jpy));
}

#[test]
fn shares_split_by_weight() {
    let split = Split::Shares(vec![(member(1), 2), (member(2), 1)]);
    assert_eq!(minors(&split.apply(eur(9_000)).unwrap()), [6_000, 3_000]);
    assert_eq!(minors(&split.apply(eur(100)).unwrap()), [67, 33]);
}

#[test]
fn percent_split_in_basis_points() {
    let split = Split::Percent(vec![
        (member(1), 3_333),
        (member(2), 3_333),
        (member(3), 3_334),
    ]);
    assert_eq!(
        minors(&split.apply(eur(10_000)).unwrap()),
        [3_333, 3_333, 3_334]
    );
    assert_eq!(minors(&split.apply(eur(100)).unwrap()), [33, 33, 34]);
}

#[test]
fn percent_split_must_add_up_to_hundred_percent() {
    let split = Split::Percent(vec![(member(1), 5_000), (member(2), 4_999)]);
    assert_eq!(split.apply(eur(100)), Err(SplitError::PercentSum(9_999)));
}

#[test]
fn exact_split_keeps_the_amounts() {
    let split = Split::Exact(vec![(member(1), 1_250), (member(2), 750)]);
    assert_eq!(minors(&split.apply(eur(2_000)).unwrap()), [1_250, 750]);
}

#[test]
fn exact_split_must_add_up_to_the_total() {
    let split = Split::Exact(vec![(member(1), 1_250), (member(2), 700)]);
    assert_eq!(
        split.apply(eur(2_000)),
        Err(SplitError::ExactSum {
            expected: 2_000,
            actual: 1_950
        })
    );
}

#[test]
fn rejects_invalid_input() {
    let one = Split::Equal(vec![member(1)]);
    assert_eq!(one.apply(eur(0)), Err(SplitError::NonPositiveTotal));
    assert_eq!(one.apply(eur(-5)), Err(SplitError::NonPositiveTotal));
    assert_eq!(
        Split::Equal(vec![]).apply(eur(100)),
        Err(SplitError::NoParticipants)
    );
    assert_eq!(
        Split::Equal(vec![member(1), member(1)]).apply(eur(100)),
        Err(SplitError::DuplicateMember(member(1)))
    );
    assert_eq!(
        Split::Shares(vec![(member(1), 1), (member(2), 0)]).apply(eur(100)),
        Err(SplitError::NonPositiveValue(member(2)))
    );
    assert_eq!(
        Split::Exact(vec![(member(1), 150), (member(2), -50)]).apply(eur(100)),
        Err(SplitError::NonPositiveValue(member(2)))
    );
}

#[test]
fn handles_the_largest_amounts() {
    let split = Split::Shares(vec![(member(1), u32::MAX), (member(2), u32::MAX - 1)]);
    let shares = split.apply(eur(i64::MAX)).unwrap();
    let sum: i128 = shares.iter().map(|s| i128::from(s.amount.minor())).sum();
    assert_eq!(sum, i128::from(i64::MAX));
}

/// Unique members with positive weights.
fn weighted_members() -> impl Strategy<Value = Vec<(MemberId, u32)>> {
    prop::collection::btree_map(any::<u128>(), 1..=1_000_u32, 1..20).prop_map(|map| {
        map.into_iter()
            .map(|(id, weight)| (member(id), weight))
            .collect()
    })
}

/// Unique members with basis points that add up to 100 %.
fn percent_members() -> impl Strategy<Value = Vec<(MemberId, u32)>> {
    (
        prop::collection::btree_set(1..HUNDRED_PERCENT, 0..20),
        prop::collection::btree_set(any::<u128>(), 20),
    )
        .prop_map(|(cuts, ids)| {
            let bounds: Vec<u32> = std::iter::once(0)
                .chain(cuts)
                .chain(std::iter::once(HUNDRED_PERCENT))
                .collect();
            bounds
                .windows(2)
                .zip(ids)
                .map(|(pair, id)| (member(id), pair[1] - pair[0]))
                .collect()
        })
}

fn by_member(shares: &[Share]) -> BTreeMap<MemberId, i64> {
    shares
        .iter()
        .map(|share| (share.member, share.amount.minor()))
        .collect()
}

proptest! {
    #[test]
    fn proportional_shares_add_up_and_stay_within_one_unit(
        total in 1..=i64::MAX,
        weights in weighted_members(),
    ) {
        let shares = Split::Shares(weights.clone()).apply(eur(total)).unwrap();
        let sum: i128 = shares.iter().map(|s| i128::from(s.amount.minor())).sum();
        prop_assert_eq!(sum, i128::from(total));

        let weight_sum: i128 = weights.iter().map(|&(_, w)| i128::from(w)).sum();
        for (share, &(_, weight)) in shares.iter().zip(&weights) {
            let floor = i128::from(total) * i128::from(weight) / weight_sum;
            let minor = i128::from(share.amount.minor());
            prop_assert!(minor == floor || minor == floor + 1);
        }
    }

    #[test]
    fn equal_shares_differ_by_at_most_one_unit(
        total in 1..=i64::MAX,
        ids in prop::collection::btree_set(any::<u128>(), 1..20),
    ) {
        let members = ids.into_iter().map(member).collect();
        let shares = Split::Equal(members).apply(eur(total)).unwrap();
        let min = shares.iter().map(|s| s.amount.minor()).min().unwrap();
        let max = shares.iter().map(|s| s.amount.minor()).max().unwrap();
        prop_assert!(max - min <= 1);
    }

    #[test]
    fn percent_shares_add_up(total in 1..=i64::MAX, percents in percent_members()) {
        let shares = Split::Percent(percents).apply(eur(total)).unwrap();
        let sum: i128 = shares.iter().map(|s| i128::from(s.amount.minor())).sum();
        prop_assert_eq!(sum, i128::from(total));
    }

    #[test]
    fn result_does_not_depend_on_input_order(
        total in 1..1_000_000_i64,
        (weights, shuffled) in weighted_members()
            .prop_flat_map(|w| (Just(w.clone()), Just(w).prop_shuffle())),
    ) {
        let original = Split::Shares(weights).apply(eur(total)).unwrap();
        let reordered = Split::Shares(shuffled).apply(eur(total)).unwrap();
        prop_assert_eq!(by_member(&original), by_member(&reordered));
    }
}

#[test]
fn splits_round_trip_through_their_values() {
    for split in [
        Split::Equal(vec![member(2), member(1)]),
        Split::Shares(vec![(member(1), 2), (member(2), 1)]),
        Split::Percent(vec![(member(1), 2_500), (member(2), 7_500)]),
        Split::Exact(vec![(member(1), 100), (member(2), 900)]),
    ] {
        let rebuilt = Split::from_values(split.method(), split.values()).unwrap();
        assert_eq!(rebuilt, split);
    }
}

#[test]
fn values_must_fit_the_method() {
    let one = |value| [(member(1), value)];
    assert_eq!(
        Split::from_values(SplitMethod::Equal, one(Some(1))),
        Err(SplitError::UnexpectedValue(member(1)))
    );
    for method in [
        SplitMethod::Shares,
        SplitMethod::Percent,
        SplitMethod::Exact,
    ] {
        assert_eq!(
            Split::from_values(method, one(None)),
            Err(SplitError::MissingValue(member(1)))
        );
    }
    assert_eq!(
        Split::from_values(SplitMethod::Shares, one(Some(0))),
        Err(SplitError::NonPositiveValue(member(1)))
    );
    assert_eq!(
        Split::from_values(SplitMethod::Percent, one(Some(i64::from(u32::MAX) + 1))),
        Err(SplitError::ValueTooLarge(member(1)))
    );
    // Fixed amounts are checked when the split is applied.
    assert_eq!(
        Split::from_values(SplitMethod::Exact, one(Some(-5))),
        Ok(Split::Exact(vec![(member(1), -5)]))
    );
}
