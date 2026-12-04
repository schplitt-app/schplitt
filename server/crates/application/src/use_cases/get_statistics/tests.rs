//! Unit tests for statistics.

use chrono::NaiveDate;
use domain::{
    CategoryFilter, CategorySum, Currency, ExpenseDetails, MemberSum, Money, Payers, Period, Split,
};

use super::*;
use crate::testing::{GROCERIES, Trip};
use crate::use_cases::DeleteExpense;

fn eur(minor: i64) -> Money {
    Money::new(minor, Currency::from_code("EUR").unwrap())
}

fn day(month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, month, day).unwrap()
}

fn statistics(trip: &Trip) -> GetStatistics {
    GetStatistics::new(trip.groups.clone(), trip.groups.clone())
}

/// Dinner on 1 November (90 € by Alice for three), and groceries on
/// 20 October (30 € by Bob for Alice and Bob).
async fn dinner_and_groceries(trip: &Trip) {
    trip.record(&trip.alice, &trip.dinner()).await;
    let groceries = ExpenseDetails {
        category: Some(GROCERIES),
        spent_on: day(10, 20),
        amount: eur(3_000),
        payers: Payers::one(trip.bob_member.id, eur(3_000)).unwrap(),
        split: Split::Equal(vec![trip.alice_member.id, trip.bob_member.id]),
        ..trip.dinner()
    };
    trip.record(&trip.bob, &groceries).await;
}

#[tokio::test]
async fn sums_whole_expenses_by_category_month_and_member() {
    let trip = Trip::trusting();
    dinner_and_groceries(&trip).await;
    // A payment is no expense.
    trip.pay(&trip.bob, &trip.transfer()).await;

    let sums = statistics(&trip)
        .execute(trip.bob.id, trip.id, &StatisticsFilter::default())
        .await
        .unwrap();
    assert_eq!(sums.total(), eur(12_000));
    assert_eq!(
        sums.categories(),
        [
            CategorySum {
                category: None,
                amount: eur(9_000)
            },
            CategorySum {
                category: Some(GROCERIES),
                amount: eur(3_000)
            },
        ]
    );
    let months: Vec<_> = sums.months().iter().map(|m| (m.month, m.amount)).collect();
    assert_eq!(months, [(day(10, 1), eur(3_000)), (day(11, 1), eur(9_000))]);
    let mut members = vec![
        MemberSum {
            member: trip.alice_member.id,
            paid: eur(9_000),
            share: eur(4_500),
        },
        MemberSum {
            member: trip.bob_member.id,
            paid: eur(3_000),
            share: eur(4_500),
        },
        MemberSum {
            member: trip.carol.id,
            paid: eur(0),
            share: eur(3_000),
        },
    ];
    members.sort_by_key(|sum| sum.member);
    assert_eq!(sums.members(), members);
}

#[tokio::test]
async fn a_member_counts_only_their_shares_and_what_they_paid() {
    let trip = Trip::trusting();
    dinner_and_groceries(&trip).await;
    let filter = StatisticsFilter {
        member: Some(trip.carol.id),
        ..StatisticsFilter::default()
    };
    let sums = statistics(&trip)
        .execute(trip.alice.id, trip.id, &filter)
        .await
        .unwrap();
    assert_eq!(sums.total(), eur(3_000));
    assert_eq!(
        sums.categories(),
        [CategorySum {
            category: None,
            amount: eur(3_000)
        }]
    );
    assert_eq!(
        sums.members(),
        [MemberSum {
            member: trip.carol.id,
            paid: eur(0),
            share: eur(3_000)
        }]
    );

    let filter = StatisticsFilter {
        member: Some(trip.bob_member.id),
        ..StatisticsFilter::default()
    };
    let sums = statistics(&trip)
        .execute(trip.alice.id, trip.id, &filter)
        .await
        .unwrap();
    assert_eq!(sums.total(), eur(4_500));
    assert_eq!(
        sums.members(),
        [MemberSum {
            member: trip.bob_member.id,
            paid: eur(3_000),
            share: eur(4_500)
        }]
    );
}

#[tokio::test]
async fn period_and_category_choose_the_expenses() {
    let trip = Trip::trusting();
    dinner_and_groceries(&trip).await;
    let execute = async |filter: StatisticsFilter| {
        statistics(&trip)
            .execute(trip.alice.id, trip.id, &filter)
            .await
            .unwrap()
            .total()
    };

    let november = Period::new(Some(day(11, 1)), Some(day(11, 30))).unwrap();
    let in_november = StatisticsFilter {
        period: november,
        ..StatisticsFilter::default()
    };
    assert_eq!(execute(in_november).await, eur(9_000));
    let until_dinner = Period::new(None, Some(day(11, 1))).unwrap();
    let until = StatisticsFilter {
        period: until_dinner,
        ..StatisticsFilter::default()
    };
    assert_eq!(execute(until).await, eur(12_000));

    let groceries = StatisticsFilter {
        category: CategoryFilter::Only(GROCERIES),
        ..StatisticsFilter::default()
    };
    assert_eq!(execute(groceries).await, eur(3_000));
    let uncategorized = StatisticsFilter {
        category: CategoryFilter::Uncategorized,
        ..StatisticsFilter::default()
    };
    assert_eq!(execute(uncategorized).await, eur(9_000));
    let nothing = StatisticsFilter {
        period: november,
        category: CategoryFilter::Only(GROCERIES),
        member: None,
    };
    assert_eq!(execute(nothing).await, eur(0));
}

#[tokio::test]
async fn deleted_expenses_do_not_count() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, 1)
        .await
        .unwrap();
    let sums = statistics(&trip)
        .execute(trip.alice.id, trip.id, &StatisticsFilter::default())
        .await
        .unwrap();
    assert_eq!(sums.total(), eur(0));
    assert_eq!(sums.members(), []);
}

#[tokio::test]
async fn strangers_see_no_statistics() {
    let trip = Trip::trusting();
    let result = statistics(&trip)
        .execute(trip.mallory.id, trip.id, &StatisticsFilter::default())
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
