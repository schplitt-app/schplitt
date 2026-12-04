//! Unit tests for revoking invites.

use domain::{Invite, InviteLifetime, NewInvite, Role, User};

use super::*;
use crate::testing::{Trip, user};

fn invite(trip: &Trip, by: &User) -> Invite {
    trip.groups
        .invite_now(
            trip.id,
            &NewInvite::for_anyone(InviteLifetime::default(), None),
            by,
        )
        .invite
}

fn revoke(trip: &Trip) -> RevokeInvite {
    RevokeInvite::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn members_revoke_their_own_invites() {
    let trip = Trip::trusting();
    let by_bob = invite(&trip, &trip.bob);
    revoke(&trip)
        .execute(trip.bob.id, trip.id, by_bob.id)
        .await
        .unwrap();
    // Revoked already.
    let again = revoke(&trip).execute(trip.bob.id, trip.id, by_bob.id).await;
    assert!(matches!(again, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn members_do_not_revoke_invites_of_others() {
    let trip = Trip::trusting();
    let dave = user(4, "Dave");
    trip.groups.add_user(trip.id, &dave, Role::Member);
    let by_bob = invite(&trip, &trip.bob);
    let result = revoke(&trip).execute(dave.id, trip.id, by_bob.id).await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    // Owners revoke every invite.
    revoke(&trip)
        .execute(trip.alice.id, trip.id, by_bob.id)
        .await
        .unwrap();
}

#[tokio::test]
async fn strangers_do_not_find_the_invite() {
    let trip = Trip::trusting();
    let by_alice = invite(&trip, &trip.alice);
    let result = revoke(&trip)
        .execute(trip.mallory.id, trip.id, by_alice.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
