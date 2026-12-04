//! Unit tests for adding receipts.

use bytes::Bytes;

use super::*;
use crate::testing::{InMemoryReceiptStorage, Trip, jpeg, receipt_id};

fn add(trip: &Trip, storage: &Arc<InMemoryReceiptStorage>, max_bytes: u64) -> AddReceipt {
    AddReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage.clone(),
        max_bytes,
    )
}

#[tokio::test]
async fn stores_the_file_and_the_receipt() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let added = add(&trip, &storage, 1024)
        .execute(trip.bob.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
        .await
        .unwrap();
    assert!(added.created);
    let receipt = added.receipt;
    assert_eq!(receipt.id, receipt_id(1));
    assert_eq!(receipt.expense, dinner.id);
    assert_eq!(receipt.kind, ReceiptType::Jpeg);
    assert_eq!(receipt.size, 11);
    assert_eq!(receipt.created_by, Some(trip.bob_member.id));
    let keys = storage.keys();
    assert_eq!(keys.len(), 1);
    assert!(keys[0].ends_with(&receipt.hash.to_string()));
}

#[tokio::test]
async fn the_same_upload_again_changes_nothing_another_file_is_refused() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let add = add(&trip, &storage, 1024);
    let first = add
        .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
        .await
        .unwrap();
    let again = add
        .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
        .await
        .unwrap();
    assert!(!again.created);
    assert_eq!(again.receipt, first.receipt);
    let other = add
        .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(2))
        .await;
    assert!(matches!(other, Err(GroupError::IdTaken)));
    assert_eq!(storage.keys().len(), 1);
}

#[tokio::test]
async fn only_who_may_change_the_expense_adds_receipts() {
    let trip = Trip::strict();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let add = add(&trip, &storage, 1024);
    let bob = add
        .execute(trip.bob.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
        .await;
    assert!(matches!(bob, Err(GroupError::Forbidden)));
    let stranger = add
        .execute(trip.mallory.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));
    assert_eq!(storage.keys(), Vec::<String>::new());
}

#[tokio::test]
async fn files_must_be_receipts_of_a_limited_size() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let add = add(&trip, &storage, 11);
    let html = add
        .execute(
            trip.alice.id,
            trip.id,
            dinner.id,
            receipt_id(1),
            Bytes::from_static(b"<html>"),
        )
        .await;
    assert!(matches!(html, Err(GroupError::NotAReceipt)));
    let mut large = jpeg(1).to_vec();
    large.push(0);
    let large = add
        .execute(
            trip.alice.id,
            trip.id,
            dinner.id,
            receipt_id(1),
            large.into(),
        )
        .await;
    assert!(matches!(large, Err(GroupError::ReceiptTooLarge)));
}

#[tokio::test]
async fn an_expense_has_a_limited_number_of_receipts() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let add = add(&trip, &storage, 1024);
    for n in 0..Receipt::MAX_PER_EXPENSE {
        let n = u8::try_from(n).unwrap();
        add.execute(
            trip.alice.id,
            trip.id,
            dinner.id,
            receipt_id(n.into()),
            jpeg(n),
        )
        .await
        .unwrap();
    }
    let one_more = add
        .execute(trip.alice.id, trip.id, dinner.id, receipt_id(99), jpeg(99))
        .await;
    assert!(matches!(one_more, Err(GroupError::TooManyReceipts)));
}
