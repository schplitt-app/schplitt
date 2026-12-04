//! Unit tests for deleting groups.

use super::*;
use crate::testing::Trip;
use crate::use_cases::ListGroups;

#[tokio::test]
async fn owners_delete_the_group_for_everyone() {
    let trip = Trip::trusting();
    DeleteGroup::new(trip.groups.clone())
        .execute(trip.alice.id, trip.id, 1)
        .await
        .unwrap();
    let list = ListGroups::new(trip.groups);
    assert_eq!(list.execute(trip.alice.id).await.unwrap(), []);
    assert_eq!(list.execute(trip.bob.id).await.unwrap(), []);
}

#[tokio::test]
async fn members_cannot_delete_the_group() {
    let trip = Trip::trusting();
    let result = DeleteGroup::new(trip.groups)
        .execute(trip.bob.id, trip.id, 1)
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}

#[tokio::test]
async fn an_outdated_version_conflicts() {
    let trip = Trip::trusting();
    let result = DeleteGroup::new(trip.groups)
        .execute(trip.alice.id, trip.id, 7)
        .await;
    assert!(matches!(result, Err(GroupError::VersionConflict)));
}
