//! `PgBalanceRepository` against `PostgreSQL`.

use application::ports::{ExpenseRepository, PaymentRepository};
use chrono::NaiveDate;
use domain::{
    ExpenseDetails, ExpenseTitle, Money, Payers, PaymentDetails, RateSnapshot, RateSource, Split,
    parse_rate,
};

use application::ports::GroupRepository;

use super::*;
use crate::postgres::testing::{Trip, eur, trip};
use crate::postgres::{MIGRATOR, PgExpenseRepository, PgPaymentRepository};

/// 90 € paid by Alice, split equally among Alice, Bob and Carol.
fn dinner(trip: &Trip) -> ExpenseDetails {
    ExpenseDetails {
        title: ExpenseTitle::parse("Dinner").unwrap(),
        category: None,
        spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
        amount: Money::new(9_000, eur()),
        rate: None,
        payers: Payers::one(trip.alice_member, Money::new(9_000, eur())).unwrap(),
        split: Split::Equal(vec![trip.alice_member, trip.bob, trip.carol]),
        note: None,
    }
}

/// The balances of the trip as (member, minor units), ordered by member.
async fn net(balances: &PgBalanceRepository, trip: &Trip) -> Vec<(MemberId, i64)> {
    let found = balances.balances(trip.id).await.unwrap().unwrap();
    assert_eq!(found.currency(), eur());
    found
        .iter()
        .map(|(member, amount)| (member, amount.minor()))
        .collect()
}

/// The balances ordered by member, as the repository returns them.
fn sorted(balances: &[(MemberId, i64)]) -> Vec<(MemberId, i64)> {
    let mut sorted = balances.to_vec();
    sorted.sort_unstable();
    sorted
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn adds_up_expenses_and_payments(pool: PgPool) {
    let trip = trip(&pool).await;
    let expenses = PgExpenseRepository::new(pool.clone());
    let payments = PgPaymentRepository::new(pool.clone());
    let balances = PgBalanceRepository::new(pool.clone());
    assert_eq!(net(&balances, &trip).await, []);

    let details = dinner(&trip);
    let amounts = details.amounts(eur()).unwrap();
    let added = expenses
        .add(trip.id, None, &details, &amounts, trip.alice.id)
        .await
        .unwrap();
    // 100 USD at 0.9234, paid by Bob for Carol alone.
    let dollars = ExpenseDetails {
        amount: Money::new(10_000, domain::Currency::from_code("USD").unwrap()),
        rate: Some(RateSnapshot {
            value: parse_rate("0.9234").unwrap(),
            source: RateSource::Manual,
        }),
        payers: Payers::one(
            trip.bob,
            Money::new(10_000, domain::Currency::from_code("USD").unwrap()),
        )
        .unwrap(),
        split: Split::Equal(vec![trip.carol]),
        ..dinner(&trip)
    };
    let amounts = dollars.amounts(eur()).unwrap();
    expenses
        .add(trip.id, None, &dollars, &amounts, trip.alice.id)
        .await
        .unwrap();
    // Carol pays Alice 30 €.
    let paid = PaymentDetails {
        from: trip.carol,
        to: trip.alice_member,
        amount: Money::new(3_000, eur()),
        rate: None,
        paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
        note: None,
    };
    payments
        .add(
            trip.id,
            None,
            &paid,
            paid.base_amount(eur()).unwrap(),
            trip.alice.id,
        )
        .await
        .unwrap();

    let found = net(&balances, &trip).await;
    assert_eq!(
        found,
        sorted(&[
            (trip.alice_member, 6_000 - 3_000),
            (trip.bob, -3_000 + 9_234),
            (trip.carol, -3_000 - 9_234 + 3_000),
        ])
    );
    // The list of groups tells Alice her own balance, added up alike.
    let own = |groups: Vec<application::ports::GroupSummary>| groups[0].balance;
    assert_eq!(
        own(trip.groups.list_for_user(trip.alice.id).await.unwrap()),
        3_000
    );

    // Deleted entries no longer count.
    expenses
        .delete(trip.id, added.id, 1, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(
        net(&balances, &trip).await,
        sorted(&[
            (trip.alice_member, -3_000),
            (trip.bob, 9_234),
            (trip.carol, -9_234 + 3_000),
        ])
    );
    assert_eq!(
        own(trip.groups.list_for_user(trip.alice.id).await.unwrap()),
        -3_000
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn settled_members_are_left_out(pool: PgPool) {
    let trip = trip(&pool).await;
    let payments = PgPaymentRepository::new(pool.clone());
    let balances = PgBalanceRepository::new(pool.clone());
    let there = PaymentDetails {
        from: trip.bob,
        to: trip.carol,
        amount: Money::new(500, eur()),
        rate: None,
        paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
        note: None,
    };
    let back = PaymentDetails {
        from: trip.carol,
        to: trip.bob,
        ..there.clone()
    };
    for details in [&there, &back] {
        payments
            .add(trip.id, None, details, details.amount, trip.alice.id)
            .await
            .unwrap();
    }
    assert_eq!(net(&balances, &trip).await, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_groups_have_no_balances(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    let balances = PgBalanceRepository::new(pool.clone());
    assert_eq!(balances.balances(trip.id).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn credits_every_payer_with_what_they_paid(pool: PgPool) {
    let trip = trip(&pool).await;
    let expenses = PgExpenseRepository::new(pool.clone());
    let balances = PgBalanceRepository::new(pool.clone());
    // Alice pays 60 €, Bob 30 € of the dinner for three.
    let details = ExpenseDetails {
        payers: Payers::new([(trip.alice_member, 6_000), (trip.bob, 3_000)]).unwrap(),
        ..dinner(&trip)
    };
    let amounts = details.amounts(eur()).unwrap();
    expenses
        .add(trip.id, None, &details, &amounts, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(
        net(&balances, &trip).await,
        sorted(&[(trip.alice_member, 3_000), (trip.carol, -3_000)])
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn knows_who_was_together_in_an_entry(pool: PgPool) {
    let trip = trip(&pool).await;
    let expenses = PgExpenseRepository::new(pool.clone());
    let payments = PgPaymentRepository::new(pool.clone());
    let balances = PgBalanceRepository::new(pool.clone());
    // Bob pays 20 € for himself and Alice, then gives Carol 5 €.
    let lunch = ExpenseDetails {
        payers: Payers::one(trip.bob, Money::new(2_000, eur())).unwrap(),
        amount: Money::new(2_000, eur()),
        split: Split::Equal(vec![trip.alice_member, trip.bob]),
        ..dinner(&trip)
    };
    let amounts = lunch.amounts(eur()).unwrap();
    expenses
        .add(trip.id, None, &lunch, &amounts, trip.alice.id)
        .await
        .unwrap();
    let cash = PaymentDetails {
        from: trip.bob,
        to: trip.carol,
        amount: Money::new(500, eur()),
        rate: None,
        paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
        note: None,
    };
    payments
        .add(trip.id, None, &cash, cash.amount, trip.alice.id)
        .await
        .unwrap();
    // A deleted dinner of all three does not count.
    let details = dinner(&trip);
    let amounts = details.amounts(eur()).unwrap();
    let deleted = expenses
        .add(trip.id, None, &details, &amounts, trip.alice.id)
        .await
        .unwrap();
    expenses
        .delete(trip.id, deleted.id, 1, trip.alice.id)
        .await
        .unwrap();

    let found = balances.balances(trip.id).await.unwrap().unwrap();
    assert!(found.knows(trip.alice_member, trip.bob));
    assert!(found.knows(trip.carol, trip.bob));
    assert!(!found.knows(trip.alice_member, trip.carol));
}
