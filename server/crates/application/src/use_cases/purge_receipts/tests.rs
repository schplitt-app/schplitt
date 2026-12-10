//! Unit tests for removing the files of deleted receipts.

use super::*;
use crate::testing::{InMemoryReceiptStorage, Trip, jpeg, receipt_id};
use crate::use_cases::{AddReceipt, DeleteExpense, DeleteReceipt};

#[tokio::test]
async fn removes_the_files_of_deleted_receipts_and_expenses_only() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let add = AddReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage.clone(),
        1024,
    );
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let lunch = trip.record(&trip.alice, &trip.dinner()).await;
    let mut kept = None;
    for (n, expense) in [(1, dinner.id), (2, dinner.id), (3, lunch.id)] {
        let added = add
            .execute(
                trip.alice.id,
                trip.id,
                expense,
                receipt_id(n),
                jpeg(n.try_into().unwrap()),
            )
            .await
            .unwrap();
        if n == 2 {
            kept = Some(added.receipt);
        }
    }
    DeleteReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
    )
    .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), 1)
    .await
    .unwrap();
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, lunch.id, lunch.version)
        .await
        .unwrap();

    let purge = PurgeReceipts::new(trip.groups.clone(), storage.clone());
    assert_eq!(purge.execute().await.unwrap(), 2);
    let keys = storage.keys();
    assert_eq!(keys.len(), 1);
    assert!(keys[0].ends_with(&kept.unwrap().hash.to_string()));
    assert_eq!(purge.execute().await.unwrap(), 0);
}

#[tokio::test]
async fn a_file_the_storage_refuses_is_tried_again_later() {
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
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, dinner.version)
        .await
        .unwrap();
    let purge = PurgeReceipts::new(trip.groups.clone(), storage.clone());

    storage
        .broken
        .store(true, std::sync::atomic::Ordering::SeqCst);
    assert_eq!(purge.execute().await.unwrap(), 0);
    storage
        .broken
        .store(false, std::sync::atomic::Ordering::SeqCst);
    assert_eq!(purge.execute().await.unwrap(), 1);
    assert_eq!(storage.keys(), Vec::<String>::new());
}

#[tokio::test]
async fn removes_thumbnails_with_their_files() {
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
    .with_thumbnails(Arc::new(crate::testing::FixedThumbnailMaker))
    .execute(trip.alice.id, trip.id, dinner.id, receipt_id(1), jpeg(1))
    .await
    .unwrap();
    assert_eq!(storage.keys().len(), 2);
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, dinner.version)
        .await
        .unwrap();

    let purge = PurgeReceipts::new(trip.groups.clone(), storage.clone());
    assert_eq!(purge.execute().await.unwrap(), 1);
    assert_eq!(storage.keys(), Vec::<String>::new());
}
