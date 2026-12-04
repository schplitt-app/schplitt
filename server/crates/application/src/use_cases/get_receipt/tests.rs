//! Unit tests for getting a receipt with its file.

use std::sync::atomic::Ordering;

use super::*;
use crate::testing::{InMemoryReceiptStorage, Trip, jpeg, receipt_id};
use crate::use_cases::AddReceipt;

#[tokio::test]
async fn members_get_the_file() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    AddReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage.clone(),
        1024,
    )
    .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
    .await
    .unwrap();
    let get = GetReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage.clone(),
    );

    let (receipt, content) = get
        .execute(trip.bob.id, trip.id, dinner.id, receipt_id(1))
        .await
        .unwrap();
    assert_eq!(receipt.id, receipt_id(1));
    assert_eq!(content, jpeg(1));
    let unknown = get
        .execute(trip.bob.id, trip.id, dinner.id, receipt_id(2))
        .await;
    assert!(matches!(unknown, Err(GroupError::NotFound)));
    let stranger = get
        .execute(trip.mallory.id, trip.id, dinner.id, receipt_id(1))
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    storage.broken.store(true, Ordering::SeqCst);
    let broken = get
        .execute(trip.bob.id, trip.id, dinner.id, receipt_id(1))
        .await;
    assert!(matches!(broken, Err(GroupError::Storage(_))));
}
