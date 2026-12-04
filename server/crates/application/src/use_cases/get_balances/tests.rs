//! Unit tests for balances.

use domain::{Currency, Money};

use super::*;
use crate::ports::GroupRepository;
use crate::testing::Trip;
use crate::use_cases::DeleteExpense;

fn eur(minor: i64) -> Money {
    Money::new(minor, Currency::from_code("EUR").unwrap())
}

fn balances(trip: &Trip) -> GetBalances {
    GetBalances::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn expenses_and_payments_make_the_balances() {
    let trip = Trip::trusting();
    // Alice paid 90 € for three: Bob and Carol owe her 30 € each.
    trip.record(&trip.alice, &trip.dinner()).await;
    let owed = balances(&trip).execute(trip.bob.id, trip.id).await.unwrap();
    assert_eq!(owed.of(trip.alice_member.id), eur(6_000));
    assert_eq!(owed.of(trip.bob_member.id), eur(-3_000));
    assert_eq!(owed.of(trip.carol.id), eur(-3_000));
    assert_eq!(owed.transfers().len(), 2);

    // Bob pays Alice back.
    trip.pay(&trip.bob, &trip.transfer()).await;
    let owed = balances(&trip).execute(trip.bob.id, trip.id).await.unwrap();
    assert_eq!(owed.of(trip.alice_member.id), eur(3_000));
    assert_eq!(owed.of(trip.bob_member.id), eur(0));
    let transfers = owed.transfers();
    assert_eq!(transfers.len(), 1);
    assert_eq!(
        (transfers[0].from, transfers[0].to, transfers[0].amount),
        (trip.carol.id, trip.alice_member.id, eur(3_000))
    );
}

#[tokio::test]
async fn deleted_expenses_do_not_count() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, 1)
        .await
        .unwrap();
    let owed = balances(&trip)
        .execute(trip.alice.id, trip.id)
        .await
        .unwrap();
    assert_eq!(owed.iter().count(), 0);
    assert_eq!(owed.transfers(), []);
}

#[tokio::test]
async fn removed_members_keep_their_balance() {
    let trip = Trip::trusting();
    trip.record(&trip.alice, &trip.dinner()).await;
    trip.groups
        .remove_member(trip.id, trip.carol.id, 1, trip.alice.id)
        .await
        .unwrap();
    let owed = balances(&trip)
        .execute(trip.alice.id, trip.id)
        .await
        .unwrap();
    assert_eq!(owed.of(trip.carol.id), eur(-3_000));
    let removed = trip.groups.removed_members(trip.id).await.unwrap();
    assert_eq!(removed[0].id, trip.carol.id);
}

#[tokio::test]
async fn strangers_see_no_balances() {
    let trip = Trip::trusting();
    let result = balances(&trip).execute(trip.mallory.id, trip.id).await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
