//! Unit tests for deleting expenses.

use super::*;
use crate::testing::Trip;
use crate::use_cases::GetExpense;

fn delete(trip: &Trip) -> DeleteExpense {
    DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn deleted_expenses_are_gone() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    delete(&trip)
        .execute(trip.bob.id, trip.id, dinner.id, 1)
        .await
        .unwrap();
    let found = GetExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id)
        .await;
    assert!(matches!(found, Err(GroupError::NotFound)));
    let again = delete(&trip)
        .execute(trip.alice.id, trip.id, dinner.id, 2)
        .await;
    assert!(matches!(again, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn in_a_strict_group_members_delete_only_their_own() {
    let trip = Trip::strict();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let result = delete(&trip)
        .execute(trip.bob.id, trip.id, dinner.id, 1)
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    let outdated = delete(&trip)
        .execute(trip.alice.id, trip.id, dinner.id, 2)
        .await;
    assert!(matches!(outdated, Err(GroupError::VersionConflict)));
    assert!(
        delete(&trip)
            .execute(trip.alice.id, trip.id, dinner.id, 1)
            .await
            .is_ok()
    );
}
