//! Unit tests for listing invites.

use domain::{InviteLifetime, NewInvite, User};

use super::*;
use crate::testing::Trip;

fn invite(trip: &Trip, by: &User) -> Invite {
    trip.groups
        .invite_now(
            trip.id,
            &NewInvite::for_anyone(InviteLifetime::default(), None),
            by,
        )
        .invite
}

fn list(trip: &Trip) -> ListInvites {
    ListInvites::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn lists_invites_that_work() {
    let trip = Trip::trusting();
    let by_alice = invite(&trip, &trip.alice);
    let by_bob = invite(&trip, &trip.bob);
    let expired = invite(&trip, &trip.alice);
    trip.groups.expire_invite(expired.id);
    let revoked = invite(&trip, &trip.alice);
    trip.groups
        .revoke(trip.id, revoked.id, trip.alice.id)
        .await
        .unwrap();

    let invites = list(&trip).execute(trip.bob.id, trip.id).await.unwrap();
    assert_eq!(
        invites,
        [
            GroupInvite {
                invite: by_alice,
                created_by: trip.alice_member.id,
            },
            GroupInvite {
                invite: by_bob,
                created_by: trip.bob_member.id,
            },
        ]
    );
}

#[tokio::test]
async fn leaves_out_invites_of_members_who_left() {
    let trip = Trip::trusting();
    invite(&trip, &trip.bob);
    trip.groups
        .remove_member(trip.id, trip.bob_member.id, 1, trip.bob.id)
        .await
        .unwrap();
    let invites = list(&trip).execute(trip.alice.id, trip.id).await.unwrap();
    assert_eq!(invites, []);
}

#[tokio::test]
async fn only_those_who_may_invite_see_invites() {
    let trip = Trip::strict();
    let result = list(&trip).execute(trip.bob.id, trip.id).await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    let result = list(&trip).execute(trip.mallory.id, trip.id).await;
    assert!(matches!(result, Err(GroupError::NotFound)));
    assert!(list(&trip).execute(trip.alice.id, trip.id).await.is_ok());
}
