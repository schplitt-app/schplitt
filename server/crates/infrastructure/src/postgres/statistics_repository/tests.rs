//! `PgStatisticsRepository` against `PostgreSQL`.

use application::ports::{ExpenseRepository, GroupRepository, PaymentRepository};
use domain::{
    CategorySum, ExpenseDetails, ExpenseTitle, MemberSum, Money, Payers, PaymentDetails, Period,
    RateSnapshot, RateSource, Split, parse_rate,
};

use super::*;
use crate::postgres::testing::{Trip, eur, trip};
use crate::postgres::{MIGRATOR, PgExpenseRepository, PgPaymentRepository};

/// The built-in category `groceries`.
const GROCERIES: CategoryId =
    CategoryId::from_uuid(Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0001));

fn day(month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, month, day).unwrap()
}

/// 90 € on 1 November paid by Alice, split equally among Alice, Bob and
/// Carol.
fn dinner(trip: &Trip) -> ExpenseDetails {
    ExpenseDetails {
        title: ExpenseTitle::parse("Dinner").unwrap(),
        category: None,
        spent_on: day(11, 1),
        amount: Money::new(9_000, eur()),
        rate: None,
        payers: Payers::one(trip.alice_member, Money::new(9_000, eur())).unwrap(),
        split: Split::Equal(vec![trip.alice_member, trip.bob, trip.carol]),
        note: None,
    }
}

/// The dinner; 100 USD at 0.9234 for groceries on 20 October, paid by Bob
/// for Bob and Carol; and a payment, which does not count.
async fn record(pool: &PgPool, trip: &Trip) -> domain::Expense {
    let expenses = PgExpenseRepository::new(pool.clone());
    let details = dinner(trip);
    let amounts = details.amounts(eur()).unwrap();
    let added = expenses
        .add(trip.id, None, &details, &amounts, trip.alice.id)
        .await
        .unwrap();
    let groceries = ExpenseDetails {
        category: Some(GROCERIES),
        spent_on: day(10, 20),
        amount: Money::new(10_000, Currency::from_code("USD").unwrap()),
        rate: Some(RateSnapshot {
            value: parse_rate("0.9234").unwrap(),
            source: RateSource::Manual,
        }),
        payers: Payers::one(
            trip.bob,
            Money::new(10_000, Currency::from_code("USD").unwrap()),
        )
        .unwrap(),
        split: Split::Equal(vec![trip.bob, trip.carol]),
        ..dinner(trip)
    };
    let amounts = groceries.amounts(eur()).unwrap();
    expenses
        .add(trip.id, None, &groceries, &amounts, trip.alice.id)
        .await
        .unwrap();
    let paid = PaymentDetails {
        from: trip.carol,
        to: trip.alice_member,
        amount: Money::new(3_000, eur()),
        rate: None,
        paid_on: day(11, 2),
        note: None,
    };
    PgPaymentRepository::new(pool.clone())
        .add(trip.id, None, &paid, paid.amount, trip.alice.id)
        .await
        .unwrap();
    added
}

async fn statistics(pool: &PgPool, trip: &Trip, filter: StatisticsFilter) -> Statistics {
    PgStatisticsRepository::new(pool.clone())
        .statistics(trip.id, &filter)
        .await
        .unwrap()
        .unwrap()
}

fn members(mut sums: Vec<MemberSum>) -> Vec<MemberSum> {
    sums.sort_by_key(|sum| sum.member);
    sums
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn adds_up_expenses_by_category_month_and_member(pool: PgPool) {
    let trip = trip(&pool).await;
    let empty = statistics(&pool, &trip, StatisticsFilter::default()).await;
    assert_eq!(empty.currency(), eur());
    assert_eq!(empty.total(), Money::new(0, eur()));
    assert_eq!(empty.members(), []);

    record(&pool, &trip).await;
    let sums = statistics(&pool, &trip, StatisticsFilter::default()).await;
    let euros = |minor| Money::new(minor, eur());
    assert_eq!(sums.total(), euros(9_000 + 9_234));
    assert_eq!(
        sums.categories(),
        [
            CategorySum {
                category: Some(GROCERIES),
                amount: euros(9_234)
            },
            CategorySum {
                category: None,
                amount: euros(9_000)
            },
        ]
    );
    let months: Vec<_> = sums.months().iter().map(|m| (m.month, m.amount)).collect();
    assert_eq!(
        months,
        [(day(10, 1), euros(9_234)), (day(11, 1), euros(9_000))]
    );
    assert_eq!(
        sums.members(),
        members(vec![
            MemberSum {
                member: trip.alice_member,
                paid: euros(9_000),
                share: euros(3_000)
            },
            MemberSum {
                member: trip.bob,
                paid: euros(9_234),
                share: euros(3_000 + 4_617)
            },
            MemberSum {
                member: trip.carol,
                paid: euros(0),
                share: euros(3_000 + 4_617)
            },
        ])
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn filters_by_period_category_and_member(pool: PgPool) {
    let trip = trip(&pool).await;
    let dinner = record(&pool, &trip).await;
    let total = async |filter| statistics(&pool, &trip, filter).await.total().minor();

    let november = Period::new(Some(day(11, 1)), Some(day(11, 30))).unwrap();
    let in_november = StatisticsFilter {
        period: november,
        ..StatisticsFilter::default()
    };
    assert_eq!(total(in_november).await, 9_000);
    let until = StatisticsFilter {
        period: Period::new(None, Some(day(10, 20))).unwrap(),
        ..StatisticsFilter::default()
    };
    assert_eq!(total(until).await, 9_234);
    let from = StatisticsFilter {
        period: Period::new(Some(day(10, 21)), None).unwrap(),
        ..StatisticsFilter::default()
    };
    assert_eq!(total(from).await, 9_000);

    let groceries = StatisticsFilter {
        category: CategoryFilter::Only(GROCERIES),
        ..StatisticsFilter::default()
    };
    assert_eq!(total(groceries).await, 9_234);
    let uncategorized = StatisticsFilter {
        category: CategoryFilter::Uncategorized,
        ..StatisticsFilter::default()
    };
    assert_eq!(total(uncategorized).await, 9_000);

    // Bob's shares, and what Bob paid.
    let bob = StatisticsFilter {
        member: Some(trip.bob),
        ..StatisticsFilter::default()
    };
    let sums = statistics(&pool, &trip, bob).await;
    assert_eq!(sums.total().minor(), 3_000 + 4_617);
    assert_eq!(
        sums.members(),
        [MemberSum {
            member: trip.bob,
            paid: Money::new(9_234, eur()),
            share: Money::new(7_617, eur()),
        }]
    );
    let bobs_dinner = StatisticsFilter {
        period: november,
        ..bob
    };
    let sums = statistics(&pool, &trip, bobs_dinner).await;
    assert_eq!(sums.total().minor(), 3_000);
    assert_eq!(sums.members()[0].paid.minor(), 0);

    // Deleted expenses no longer count.
    PgExpenseRepository::new(pool.clone())
        .delete(trip.id, dinner.id, 1, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(total(in_november).await, 0);
    assert_eq!(total(StatisticsFilter::default()).await, 9_234);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_groups_have_no_statistics(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    let found = PgStatisticsRepository::new(pool.clone())
        .statistics(trip.id, &StatisticsFilter::default())
        .await
        .unwrap();
    assert_eq!(found, None);
}
