//! Unit tests for reading one expense.

use super::*;
use crate::testing::Trip;

fn get(trip: &Trip) -> GetExpense {
    GetExpense::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn members_read_the_groups_expenses() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let found = get(&trip)
        .execute(trip.bob.id, trip.id, dinner.id)
        .await
        .unwrap();
    assert_eq!(found, dinner);
}

#[tokio::test]
async fn strangers_and_other_groups_find_nothing() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let stranger = get(&trip)
        .execute(trip.mallory.id, trip.id, dinner.id)
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    let other = Trip::trusting();
    let elsewhere = get(&other)
        .execute(other.alice.id, other.id, dinner.id)
        .await;
    assert!(matches!(elsewhere, Err(GroupError::NotFound)));
}
