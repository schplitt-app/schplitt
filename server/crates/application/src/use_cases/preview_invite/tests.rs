//! Unit tests for previewing invites.

use chrono::TimeDelta;
use domain::{Group, GroupPermissions, InviteLifetime, NewInvite, User};

use super::*;
use crate::ports::{CreatedInvite, GroupRepository, InviteRepository};
use crate::testing::{NOW, Trip};

fn invite(trip: &Trip, by: &User, new: NewInvite) -> CreatedInvite {
    trip.groups.invite_now(trip.id, &new, by)
}

fn for_anyone() -> NewInvite {
    NewInvite::for_anyone(InviteLifetime::default(), None)
}

fn preview(trip: &Trip) -> PreviewInvite {
    PreviewInvite::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn shows_the_group_and_who_invites() {
    let trip = Trip::trusting();
    let created = invite(&trip, &trip.bob, for_anyone());
    let shown = preview(&trip)
        .execute(created.token.as_str())
        .await
        .unwrap();
    assert_eq!(
        shown,
        InvitePreview {
            group_name: Name::parse("Trip").unwrap(),
            member_count: 3,
            invited_by: "Bob".to_owned(),
            placeholder_name: None,
            expires_at: NOW + TimeDelta::hours(168),
        }
    );
}

#[tokio::test]
async fn personal_invites_name_the_placeholder() {
    let trip = Trip::trusting();
    let created = invite(
        &trip,
        &trip.alice,
        NewInvite::for_placeholder(InviteLifetime::default(), trip.carol.id),
    );
    let shown = preview(&trip)
        .execute(created.token.as_str())
        .await
        .unwrap();
    assert_eq!(shown.placeholder_name.as_deref(), Some("Carol"));
}

async fn assert_invalid(trip: &Trip, token: &str) {
    let result = preview(trip).execute(token).await;
    assert!(matches!(result, Err(InviteError::Invalid)), "{result:?}");
}

#[tokio::test]
async fn unknown_expired_and_revoked_invites_are_invalid() {
    let trip = Trip::trusting();
    assert_invalid(&trip, "no-such-token").await;

    let expired = invite(&trip, &trip.alice, for_anyone());
    trip.groups.expire_invite(expired.invite.id);
    assert_invalid(&trip, expired.token.as_str()).await;

    let revoked = invite(&trip, &trip.alice, for_anyone());
    trip.groups
        .revoke(trip.id, revoked.invite.id, trip.alice.id)
        .await
        .unwrap();
    assert_invalid(&trip, revoked.token.as_str()).await;
}

#[tokio::test]
async fn invites_of_deleted_groups_are_invalid() {
    let trip = Trip::trusting();
    let created = invite(&trip, &trip.alice, for_anyone());
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    assert_invalid(&trip, created.token.as_str()).await;
}

async fn set_members_can_invite(trip: &Trip, allowed: bool) {
    let group = trip.groups.group_now(trip.id).group;
    let permissions = GroupPermissions {
        members_can_invite: allowed,
        ..group.permissions
    };
    trip.groups
        .update(
            &Group {
                permissions,
                ..group
            },
            trip.alice.id,
        )
        .await
        .unwrap();
}

#[tokio::test]
async fn invites_stop_working_for_good_when_members_may_no_longer_invite() {
    let trip = Trip::trusting();
    let by_bob = invite(&trip, &trip.bob, for_anyone());
    let by_alice = invite(&trip, &trip.alice, for_anyone());
    set_members_can_invite(&trip, false).await;
    assert_invalid(&trip, by_bob.token.as_str()).await;
    assert!(
        preview(&trip)
            .execute(by_alice.token.as_str())
            .await
            .is_ok()
    );

    set_members_can_invite(&trip, true).await;
    assert_invalid(&trip, by_bob.token.as_str()).await;
}
