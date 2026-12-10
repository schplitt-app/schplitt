//! Unit tests for removing files no receipt has.

use super::*;
use crate::testing::{InMemoryReceiptStorage, Trip, jpeg, receipt_id};
use crate::use_cases::{AddReceipt, DeleteExpense};

const DAY: Duration = Duration::from_hours(24);

#[tokio::test]
async fn removes_old_files_without_a_receipt_only() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let lunch = trip.record(&trip.alice, &trip.dinner()).await;
    let add = AddReceipt::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        storage.clone(),
        1024,
    );
    for (n, expense) in [(1, dinner.id), (2, lunch.id)] {
        add.execute(
            trip.alice.id,
            trip.id,
            expense,
            receipt_id(n),
            jpeg(n.try_into().unwrap()),
        )
        .await
        .unwrap();
    }
    // The lunch is deleted, but its file not removed yet: the purge job
    // takes care of it, and it still belongs to a receipt.
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, lunch.id, lunch.version)
        .await
        .unwrap();
    // Left behind by failed uploads: one old, one maybe still in progress.
    storage.put("receipts/old", jpeg(3)).await.unwrap();
    storage.put("receipts/new", jpeg(4)).await.unwrap();
    // A thumbnail next to a receipt's file stays; one without goes.
    let dinner_key = storage
        .keys()
        .into_iter()
        .find(|key| key.contains(&dinner.id.to_string()))
        .unwrap();
    storage
        .put(&format!("{dinner_key}.thumbnail.jpg"), jpeg(6))
        .await
        .unwrap();
    storage
        .put("receipts/old.thumbnail.jpg", jpeg(7))
        .await
        .unwrap();
    // Not a receipt's file at all: not ours to remove.
    storage.put("backups/old", jpeg(5)).await.unwrap();
    for key in storage.keys() {
        if key != "receipts/new" {
            storage.backdate(&key, DAY + Duration::from_secs(1));
        }
    }

    let sweep = SweepReceiptFiles::new(trip.groups.clone(), storage.clone());
    assert_eq!(sweep.execute().await.unwrap(), 2);

    let keys = storage.keys();
    assert_eq!(keys.len(), 5);
    assert!(keys.contains(&format!("{dinner_key}.thumbnail.jpg")));
    assert!(!keys.contains(&"receipts/old".to_owned()));
    assert!(keys.contains(&"receipts/new".to_owned()));
    assert_eq!(sweep.execute().await.unwrap(), 0);
}

#[tokio::test]
async fn a_broken_storage_is_an_error() {
    let trip = Trip::trusting();
    let storage = Arc::new(InMemoryReceiptStorage::default());
    storage
        .broken
        .store(true, std::sync::atomic::Ordering::SeqCst);

    let sweep = SweepReceiptFiles::new(trip.groups.clone(), storage);
    assert!(sweep.execute().await.is_err());
}
