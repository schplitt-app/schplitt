//! Unit and property tests for statistics.

use proptest::prelude::*;
use uuid::Uuid;

use super::*;

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn category(n: u128) -> CategoryId {
    CategoryId::from_uuid(Uuid::from_u128(n))
}

fn eur_currency() -> Currency {
    Currency::from_code("EUR").unwrap()
}

fn eur(minor: i64) -> Money {
    Money::new(minor, eur_currency())
}

fn day(month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, month, day).unwrap()
}

#[test]
fn periods_include_both_ends_and_may_be_open() {
    let november = Period::new(Some(day(11, 1)), Some(day(11, 30))).unwrap();
    assert!(november.contains(day(11, 1)));
    assert!(november.contains(day(11, 30)));
    assert!(!november.contains(day(10, 31)));
    assert!(!november.contains(day(12, 1)));

    let since = Period::new(Some(day(11, 1)), None).unwrap();
    assert!(since.contains(day(12, 31)));
    assert!(!since.contains(day(10, 31)));
    assert!(Period::default().contains(day(1, 1)));

    let one_day = Period::new(Some(day(11, 4)), Some(day(11, 4))).unwrap();
    assert!(one_day.contains(day(11, 4)));
    assert_eq!(
        Period::new(Some(day(11, 2)), Some(day(11, 1))),
        Err(InvertedPeriod)
    );
}

#[test]
fn category_filters_match_one_category_or_none() {
    let food = Some(category(1));
    assert!(CategoryFilter::All.matches(food));
    assert!(CategoryFilter::All.matches(None));
    assert!(CategoryFilter::Uncategorized.matches(None));
    assert!(!CategoryFilter::Uncategorized.matches(food));
    assert!(CategoryFilter::Only(category(1)).matches(food));
    assert!(!CategoryFilter::Only(category(1)).matches(Some(category(2))));
    assert!(!CategoryFilter::Only(category(1)).matches(None));
}

#[test]
fn sums_by_category_month_and_member() {
    let statistics = Statistics::from_sums(
        eur_currency(),
        [
            (day(10, 30), Some(category(1)), 2_000),
            (day(11, 1), Some(category(1)), 9_000),
            (day(11, 2), None, 1_000),
            (day(11, 3), Some(category(2)), 9_000),
            (day(11, 20), Some(category(1)), 500),
        ],
        [(member(1), 20_000, 10_000), (member(2), 1_500, 11_500)],
    )
    .unwrap();

    assert_eq!(statistics.currency(), eur_currency());
    assert_eq!(statistics.total(), eur(21_500));
    assert_eq!(
        statistics.categories(),
        [
            CategorySum {
                category: Some(category(1)),
                amount: eur(11_500)
            },
            CategorySum {
                category: Some(category(2)),
                amount: eur(9_000)
            },
            CategorySum {
                category: None,
                amount: eur(1_000)
            },
        ]
    );
    assert_eq!(
        statistics.months(),
        [
            MonthSum {
                month: day(10, 1),
                amount: eur(2_000),
                categories: vec![CategorySum {
                    category: Some(category(1)),
                    amount: eur(2_000)
                }],
            },
            MonthSum {
                month: day(11, 1),
                amount: eur(19_500),
                categories: vec![
                    CategorySum {
                        category: Some(category(1)),
                        amount: eur(9_500)
                    },
                    CategorySum {
                        category: Some(category(2)),
                        amount: eur(9_000)
                    },
                    CategorySum {
                        category: None,
                        amount: eur(1_000)
                    },
                ],
            },
        ]
    );
    assert_eq!(
        statistics.members(),
        [
            MemberSum {
                member: member(1),
                paid: eur(20_000),
                share: eur(10_000)
            },
            MemberSum {
                member: member(2),
                paid: eur(1_500),
                share: eur(11_500)
            },
        ]
    );
}

#[test]
fn months_order_categories_like_the_whole() {
    // Overall, category 1 is larger; in October, category 2 is.
    let statistics = Statistics::from_sums(
        eur_currency(),
        [
            (day(10, 1), Some(category(1)), 1_000),
            (day(10, 2), Some(category(2)), 3_000),
            (day(11, 1), Some(category(1)), 10_500),
            (day(11, 2), Some(category(2)), 6_000),
        ],
        [],
    )
    .unwrap();
    let order = |sums: &[CategorySum]| sums.iter().map(|sum| sum.category).collect::<Vec<_>>();
    assert_eq!(
        order(statistics.categories()),
        [Some(category(1)), Some(category(2))]
    );
    assert_eq!(
        order(&statistics.months()[0].categories),
        [Some(category(1)), Some(category(2))]
    );
}

#[test]
fn equal_sums_order_by_category_with_none_last() {
    let statistics = Statistics::from_sums(
        eur_currency(),
        [
            (day(11, 1), None, 1_000),
            (day(11, 1), Some(category(2)), 1_000),
            (day(11, 1), Some(category(1)), 1_000),
        ],
        [],
    )
    .unwrap();
    let order: Vec<_> = statistics
        .categories()
        .iter()
        .map(|sum| sum.category)
        .collect();
    assert_eq!(order, [Some(category(1)), Some(category(2)), None]);
}

#[test]
fn sums_of_zero_are_left_out() {
    let statistics = Statistics::from_sums(
        eur_currency(),
        [(day(10, 1), Some(category(1)), 0), (day(11, 1), None, 300)],
        [(member(1), 0, 0), (member(2), 0, 300), (member(3), 300, 0)],
    )
    .unwrap();
    assert_eq!(statistics.total(), eur(300));
    assert_eq!(statistics.categories().len(), 1);
    assert_eq!(statistics.months().len(), 1);
    let members: Vec<_> = statistics.members().iter().map(|sum| sum.member).collect();
    assert_eq!(members, [member(2), member(3)]);
}

#[test]
fn nothing_counted_gives_empty_statistics() {
    let statistics = Statistics::from_sums(eur_currency(), [], []).unwrap();
    assert_eq!(statistics.total(), eur(0));
    assert_eq!(statistics.categories(), []);
    assert_eq!(statistics.months(), []);
    assert_eq!(statistics.members(), []);
}

#[test]
fn sums_that_do_not_fit_are_refused() {
    let spending = [(day(11, 1), None, i64::MAX), (day(11, 2), None, 1)];
    assert_eq!(
        Statistics::from_sums(eur_currency(), spending, []),
        Err(MoneyError::Overflow)
    );
    let members = [(member(1), i64::MAX, 0), (member(1), 1, 0)];
    assert_eq!(
        Statistics::from_sums(eur_currency(), [], members),
        Err(MoneyError::Overflow)
    );
}

proptest! {
    /// Months, categories and the total always agree, whatever order
    /// and parts the sums come in.
    #[test]
    fn months_and_categories_add_up_to_the_total(
        rows in prop::collection::vec(
            (1_u32..=12, 1_u32..=28, prop::option::of(1_u128..5), 0_i64..1_000_000_000_000),
            0..40,
        ),
    ) {
        let spending = rows
            .iter()
            .map(|&(month, d, c, amount)| (day(month, d), c.map(category), amount));
        let statistics = Statistics::from_sums(eur_currency(), spending, []).unwrap();

        let expected: i64 = rows.iter().map(|row| row.3).sum();
        prop_assert_eq!(statistics.total(), eur(expected));
        let by_category: i64 = statistics.categories().iter().map(|sum| sum.amount.minor()).sum();
        prop_assert_eq!(by_category, expected);
        let by_month: i64 = statistics.months().iter().map(|sum| sum.amount.minor()).sum();
        prop_assert_eq!(by_month, expected);
        for month in statistics.months() {
            prop_assert_eq!(month.month.day(), 1);
            let parts: i64 = month.categories.iter().map(|sum| sum.amount.minor()).sum();
            prop_assert_eq!(parts, month.amount.minor());
        }
        let rank = |category| {
            statistics.categories().iter().position(|sum| sum.category == category).unwrap()
        };
        for month in statistics.months() {
            for pair in month.categories.windows(2) {
                prop_assert!(rank(pair[0].category) < rank(pair[1].category));
            }
        }
        for pair in statistics.categories().windows(2) {
            prop_assert!(pair[0].amount.minor() >= pair[1].amount.minor());
        }
    }
}
