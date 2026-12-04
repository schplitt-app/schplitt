//! Unit tests for deleting receipts.

use super::*;
use crate::testing::{InMemoryReceiptStorage, Trip, jpeg, receipt_id};
use crate::use_cases::{AddReceipt, ListReceipts};

#[tokio::test]
async fn whoever_may_change_the_expense_deletes_its_receipts() {
    let trip = Trip::strict();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let receipt = AddReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage,
        1024,
    )
    .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
    .await
    .unwrap()
    .receipt;
    let delete = DeleteReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
    );

    let bob = delete
        .execute(trip.bob.id, trip.id, dinner.id, receipt.id, receipt.version)
        .await;
    assert!(matches!(bob, Err(GroupError::Forbidden)));
    let outdated = delete
        .execute(
            trip.alice.id,
            trip.id,
            dinner.id,
            receipt.id,
            receipt.version + 1,
        )
        .await;
    assert!(matches!(outdated, Err(GroupError::VersionConflict)));
    delete
        .execute(
            trip.alice.id,
            trip.id,
            dinner.id,
            receipt.id,
            receipt.version,
        )
        .await
        .unwrap();

    let left = ListReceipts::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
    )
    .execute(trip.alice.id, trip.id, dinner.id)
    .await
    .unwrap();
    assert_eq!(left, []);
    let again = delete
        .execute(
            trip.alice.id,
            trip.id,
            dinner.id,
            receipt.id,
            receipt.version + 1,
        )
        .await;
    assert!(matches!(again, Err(GroupError::NotFound)));
}
