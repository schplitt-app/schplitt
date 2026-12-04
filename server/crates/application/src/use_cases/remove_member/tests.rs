//! Unit tests for removing members and leaving groups.

use super::*;
use crate::testing::Trip;
use crate::use_cases::GetGroup;

#[tokio::test]
async fn members_leave_and_lose_access() {
    let trip = Trip::strict();
    RemoveMember::new(trip.groups.clone())
        .execute(trip.bob.id, trip.id, trip.bob_member.id, 1)
        .await
        .unwrap();
    let result = GetGroup::new(trip.groups)
        .execute(trip.bob.id, trip.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn the_last_owner_cannot_leave() {
    let trip = Trip::trusting();
    let result = RemoveMember::new(trip.groups)
        .execute(trip.alice.id, trip.id, trip.alice_member.id, 1)
        .await;
    assert!(matches!(result, Err(GroupError::LastOwner)));
}

#[tokio::test]
async fn members_remove_others_only_in_a_trusting_group() {
    let trusting = Trip::trusting();
    RemoveMember::new(trusting.groups.clone())
        .execute(trusting.bob.id, trusting.id, trusting.carol.id, 1)
        .await
        .unwrap();
    let left = GetGroup::new(trusting.groups)
        .execute(trusting.alice.id, trusting.id)
        .await
        .unwrap();
    assert_eq!(left.members.len(), 2);

    let strict = Trip::strict();
    let result = RemoveMember::new(strict.groups)
        .execute(strict.bob.id, strict.id, strict.carol.id, 1)
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}

#[tokio::test]
async fn members_cannot_remove_owners() {
    let trip = Trip::trusting();
    let result = RemoveMember::new(trip.groups)
        .execute(trip.bob.id, trip.id, trip.alice_member.id, 1)
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}

#[tokio::test]
async fn owners_remove_members_even_in_a_strict_group() {
    let trip = Trip::strict();
    RemoveMember::new(trip.groups)
        .execute(trip.alice.id, trip.id, trip.bob_member.id, 1)
        .await
        .unwrap();
}

#[tokio::test]
async fn an_outdated_version_conflicts() {
    let trip = Trip::trusting();
    let result = RemoveMember::new(trip.groups)
        .execute(trip.alice.id, trip.id, trip.carol.id, 2)
        .await;
    assert!(matches!(result, Err(GroupError::VersionConflict)));
}
