//! Unit tests for listing receipts.

use super::*;
use crate::testing::{InMemoryReceiptStorage, Trip, jpeg, receipt_id};
use crate::use_cases::{AddReceipt, DeleteExpense};

#[tokio::test]
async fn members_see_the_receipts_of_expenses_that_are_not_deleted() {
    let trip = Trip::strict();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let added = AddReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage,
        1024,
    )
    .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
    .await
    .unwrap();
    let list = ListReceipts::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
    );

    let seen = list.execute(trip.bob.id, trip.id, dinner.id).await.unwrap();
    assert_eq!(seen, vec![added.receipt]);
    let stranger = list.execute(trip.mallory.id, trip.id, dinner.id).await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, dinner.version)
        .await
        .unwrap();
    let deleted = list.execute(trip.bob.id, trip.id, dinner.id).await;
    assert!(matches!(deleted, Err(GroupError::NotFound)));
}
