//! `PgReceiptRepository` against `PostgreSQL`.

use application::ports::{ExpenseRepository, GroupRepository};
use chrono::NaiveDate;
use domain::{Expense, ExpenseDetails, ExpenseTitle, Money, Payers, Split};

use super::*;
use crate::postgres::testing::{Trip, eur, trip};
use crate::postgres::{MIGRATOR, PgExpenseRepository};

async fn dinner(pool: &PgPool, trip: &Trip) -> Expense {
    let details = ExpenseDetails {
        title: ExpenseTitle::parse("Dinner").unwrap(),
        category: None,
        spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
        amount: Money::new(9_000, eur()),
        rate: None,
        payers: Payers::one(trip.alice_member, Money::new(9_000, eur())).unwrap(),
        split: Split::Equal(vec![trip.alice_member, trip.bob]),
        note: None,
    };
    let amounts = details.amounts(eur()).unwrap();
    PgExpenseRepository::new(pool.clone())
        .add(trip.id, None, &details, &amounts, trip.alice.id)
        .await
        .unwrap()
}

fn new_receipt(n: u8) -> NewReceipt {
    let id = ReceiptId::from_uuid(Uuid::from_u128(
        0x0190_0000_0000_7000_8000_0000_0000_0000 + u128::from(n),
    ));
    NewReceipt {
        id,
        kind: ReceiptType::Jpeg,
        size: 2_000,
        hash: ContentHash([n; 32]),
        storage_key: format!("receipts/{id}/{n}"),
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn stores_receipts_of_an_expense(pool: PgPool) {
    let trip = trip(&pool).await;
    let expense = dinner(&pool, &trip).await;
    let receipts = PgReceiptRepository::new(pool.clone());
    let added = receipts
        .add(trip.id, expense.id, &new_receipt(1), trip.alice.id)
        .await
        .unwrap();
    assert_eq!(added.id, new_receipt(1).id);
    assert_eq!(added.expense, expense.id);
    assert_eq!(added.kind, ReceiptType::Jpeg);
    assert_eq!(added.size, 2_000);
    assert_eq!(added.hash, ContentHash([1; 32]));
    assert_eq!(added.created_by, Some(trip.alice_member));
    assert_eq!(added.version, 1);

    let found = receipts
        .find(trip.id, expense.id, added.id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(found.receipt, added);
    assert_eq!(found.storage_key, new_receipt(1).storage_key);
    assert_eq!(
        receipts.list(trip.id, expense.id).await.unwrap(),
        vec![added]
    );

    let again = receipts
        .add(trip.id, expense.id, &new_receipt(1), trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::IdTaken)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_receipts_and_those_of_deleted_expenses_are_purged(pool: PgPool) {
    let trip = trip(&pool).await;
    let kept = dinner(&pool, &trip).await;
    let gone = dinner(&pool, &trip).await;
    let receipts = PgReceiptRepository::new(pool.clone());
    for (n, expense) in [(1, kept.id), (2, kept.id), (3, gone.id)] {
        receipts
            .add(trip.id, expense, &new_receipt(n), trip.alice.id)
            .await
            .unwrap();
    }
    let outdated = receipts
        .delete(trip.id, kept.id, new_receipt(1).id, 2, trip.alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    receipts
        .delete(trip.id, kept.id, new_receipt(1).id, 1, trip.alice.id)
        .await
        .unwrap();
    PgExpenseRepository::new(pool.clone())
        .delete(trip.id, gone.id, gone.version, trip.alice.id)
        .await
        .unwrap();
    // A receipt can no longer be added to the deleted expense.
    let late = receipts
        .add(trip.id, gone.id, &new_receipt(4), trip.alice.id)
        .await;
    assert!(matches!(late, Err(WriteError::NotFound)));

    let left: Vec<_> = receipts
        .list(trip.id, kept.id)
        .await
        .unwrap()
        .into_iter()
        .map(|receipt| receipt.id)
        .collect();
    assert_eq!(left, vec![new_receipt(2).id]);
    let to_purge = receipts.to_purge(None, 10).await.unwrap();
    assert_eq!(
        to_purge,
        vec![
            (new_receipt(1).id, new_receipt(1).storage_key),
            (new_receipt(3).id, new_receipt(3).storage_key),
        ]
    );
    // Deleted receipts keep their files until purged.
    let keys = [1, 2, 3].map(|n| new_receipt(n).storage_key);
    let mut known = receipts
        .known_keys(&[keys.to_vec(), vec!["receipts/stray".to_owned()]].concat())
        .await
        .unwrap();
    known.sort();
    let mut all = keys.to_vec();
    all.sort();
    assert_eq!(known, all);
    for (id, _) in to_purge {
        receipts.purged(id).await.unwrap();
    }
    assert_eq!(receipts.to_purge(None, 10).await.unwrap(), []);
    assert_eq!(
        receipts.known_keys(&keys).await.unwrap(),
        [new_receipt(2).storage_key]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn receipts_of_deleted_groups_are_gone(pool: PgPool) {
    let trip = trip(&pool).await;
    let expense = dinner(&pool, &trip).await;
    let receipts = PgReceiptRepository::new(pool.clone());
    receipts
        .add(trip.id, expense.id, &new_receipt(1), trip.alice.id)
        .await
        .unwrap();
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    assert_eq!(receipts.list(trip.id, expense.id).await.unwrap(), []);
    assert_eq!(receipts.to_purge(None, 10).await.unwrap().len(), 1);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn tells_how_long_until_the_next_upload(pool: PgPool) {
    let trip = trip(&pool).await;
    let expense = dinner(&pool, &trip).await;
    let receipts = PgReceiptRepository::new(pool.clone());
    let hour = TimeDelta::hours(1);
    for n in 1..=3 {
        receipts
            .add(trip.id, expense.id, &new_receipt(n), trip.alice.id)
            .await
            .unwrap();
    }
    // The first was added 50 minutes ago, and deleted: it still counts.
    sqlx::query("UPDATE receipts SET created_at = now() - interval '50 minutes' WHERE id = $1")
        .bind(new_receipt(1).id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();
    receipts
        .delete(trip.id, expense.id, new_receipt(1).id, 1, trip.alice.id)
        .await
        .unwrap();

    assert_eq!(
        receipts.upload_wait(trip.alice.id, hour, 4).await.unwrap(),
        None
    );
    let wait = receipts
        .upload_wait(trip.alice.id, hour, 3)
        .await
        .unwrap()
        .unwrap();
    assert!(
        wait > TimeDelta::minutes(9) && wait <= TimeDelta::minutes(10),
        "{wait}"
    );
    // With a limit of two, the latest two count: wait almost an hour.
    let wait = receipts
        .upload_wait(trip.alice.id, hour, 2)
        .await
        .unwrap()
        .unwrap();
    assert!(wait > TimeDelta::minutes(59), "{wait}");
    // Someone else added none.
    let other = crate::postgres::testing::user(&pool, "dave", "Dave").await;
    assert_eq!(receipts.upload_wait(other.id, hour, 1).await.unwrap(), None);
}
