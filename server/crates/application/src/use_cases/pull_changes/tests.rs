//! Unit tests for pulling a group's changes.

use super::*;
use crate::ports::GroupRepository;
use crate::testing::{CURSOR, Trip};
use crate::use_cases::{DeleteExpense, RemoveMember};

fn pull(trip: &Trip) -> PullChanges {
    PullChanges::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn members_pull_the_group_with_its_entries() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let transfer = trip.pay(&trip.bob, &trip.transfer()).await;

    let pulled = pull(&trip)
        .execute(trip.bob.id, trip.id, None, None)
        .await
        .unwrap();
    assert_eq!(pulled.me, trip.bob_member.id);
    let changes = pulled.changes;
    assert_eq!(changes.group, trip.groups.group_now(trip.id));
    assert_eq!(changes.expenses, vec![dinner]);
    assert_eq!(changes.payments, vec![transfer]);
    assert_eq!(changes.categories.len(), 2);
    assert_eq!(changes.cursor, CURSOR);
}

#[tokio::test]
async fn deleted_entries_come_as_ids_after_the_first_pull() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, dinner.version)
        .await
        .unwrap();

    let first = pull(&trip)
        .execute(trip.bob.id, trip.id, None, None)
        .await
        .unwrap();
    assert_eq!(first.changes.expenses, []);
    assert_eq!(first.changes.deleted_expenses, []);
    let next = pull(&trip)
        .execute(trip.bob.id, trip.id, Some(first.changes.cursor), None)
        .await
        .unwrap();
    assert_eq!(next.changes.deleted_expenses, vec![dinner.id]);
}

#[tokio::test]
async fn people_who_are_not_members_do_not_find_the_group() {
    let trip = Trip::trusting();
    let stranger = pull(&trip)
        .execute(trip.mallory.id, trip.id, None, None)
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    RemoveMember::new(trip.groups.clone())
        .execute(trip.bob.id, trip.id, trip.bob_member.id, 1)
        .await
        .unwrap();
    let removed = pull(&trip).execute(trip.bob.id, trip.id, None, None).await;
    assert!(matches!(removed, Err(GroupError::NotFound)));

    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    let deleted = pull(&trip)
        .execute(trip.alice.id, trip.id, None, None)
        .await;
    assert!(matches!(deleted, Err(GroupError::NotFound)));
}
