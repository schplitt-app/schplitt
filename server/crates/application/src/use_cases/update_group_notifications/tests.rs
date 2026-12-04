//! Unit tests for muting groups.

use super::*;
use crate::ports::MutedGroupRepository;
use crate::testing::Trip;
use crate::use_cases::GetGroupNotifications;

fn muted(trip: &Trip) -> GetGroupNotifications {
    GetGroupNotifications::new(trip.groups.clone(), trip.groups.clone())
}

fn mute(trip: &Trip) -> UpdateGroupNotifications {
    UpdateGroupNotifications::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn members_mute_and_unmute_a_group_for_themselves() {
    let trip = Trip::strict();
    assert!(!muted(&trip).execute(trip.bob.id, trip.id).await.unwrap());

    mute(&trip)
        .execute(trip.bob.id, trip.id, true)
        .await
        .unwrap();
    mute(&trip)
        .execute(trip.bob.id, trip.id, true)
        .await
        .unwrap();
    assert!(muted(&trip).execute(trip.bob.id, trip.id).await.unwrap());
    assert!(!muted(&trip).execute(trip.alice.id, trip.id).await.unwrap());
    assert!(
        trip.groups
            .is_muted(trip.id, trip.bob_member.id)
            .await
            .unwrap()
    );

    mute(&trip)
        .execute(trip.bob.id, trip.id, false)
        .await
        .unwrap();
    assert!(!muted(&trip).execute(trip.bob.id, trip.id).await.unwrap());
}

#[tokio::test]
async fn strangers_cannot_mute_a_group() {
    let trip = Trip::trusting();
    let result = mute(&trip).execute(trip.mallory.id, trip.id, true).await;
    assert!(matches!(result, Err(GroupError::NotFound)));
    let result = muted(&trip).execute(trip.mallory.id, trip.id).await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
