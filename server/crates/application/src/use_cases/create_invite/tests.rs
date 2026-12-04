//! Unit tests for creating invites.

use chrono::TimeDelta;
use domain::{InviteLifetime, MaxUses, MemberId};
use uuid::Uuid;

use super::*;
use crate::testing::{NOW, Trip};

fn create(trip: &Trip) -> CreateInvite {
    CreateInvite::new(trip.groups.clone(), trip.groups.clone())
}

fn for_anyone() -> NewInvite {
    NewInvite::for_anyone(InviteLifetime::default(), None)
}

#[tokio::test]
async fn members_invite_in_a_trusting_group() {
    let trip = Trip::trusting();
    let limit = Some(MaxUses::new(3).unwrap());
    let (created, token) = create(&trip)
        .execute(
            trip.bob.id,
            trip.id,
            &NewInvite::for_anyone(InviteLifetime::from_hours(2).unwrap(), limit),
        )
        .await
        .unwrap();
    assert_ne!(token.as_str(), "");
    assert_eq!(created.created_by, trip.bob_member.id);
    let invite = created.invite;
    assert_eq!(invite.group, trip.id);
    assert_eq!(invite.created_by, Some(trip.bob.id));
    assert_eq!(invite.max_uses, limit);
    assert_eq!(invite.uses, 0);
    assert_eq!(invite.expires_at, NOW + TimeDelta::hours(2));
}

#[tokio::test]
async fn only_owners_invite_in_a_strict_group() {
    let trip = Trip::strict();
    let result = create(&trip)
        .execute(trip.bob.id, trip.id, &for_anyone())
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    assert!(
        create(&trip)
            .execute(trip.alice.id, trip.id, &for_anyone())
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let trip = Trip::trusting();
    let result = create(&trip)
        .execute(trip.mallory.id, trip.id, &for_anyone())
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn personal_invites_are_for_placeholders_of_the_group() {
    let trip = Trip::trusting();
    let lifetime = InviteLifetime::default();
    let (created, _) = create(&trip)
        .execute(
            trip.alice.id,
            trip.id,
            &NewInvite::for_placeholder(lifetime, trip.carol.id),
        )
        .await
        .unwrap();
    assert_eq!(created.invite.placeholder, Some(trip.carol.id));
    assert_eq!(created.invite.max_uses, Some(MaxUses::ONCE));

    for member in [trip.bob_member.id, MemberId::from_uuid(Uuid::from_u128(42))] {
        let result = create(&trip)
            .execute(
                trip.alice.id,
                trip.id,
                &NewInvite::for_placeholder(lifetime, member),
            )
            .await;
        assert!(matches!(result, Err(GroupError::NotAPlaceholder)));
    }
}

#[tokio::test]
async fn personal_invites_need_managing_members() {
    let trip = Trip::new(domain::GroupPermissions {
        members_can_manage_members: false,
        ..domain::GroupPermissions::default()
    });
    let personal = NewInvite::for_placeholder(InviteLifetime::default(), trip.carol.id);
    let result = create(&trip).execute(trip.bob.id, trip.id, &personal).await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    assert!(
        create(&trip)
            .execute(trip.bob.id, trip.id, &for_anyone())
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn a_group_has_a_limited_number_of_live_invites() {
    let trip = Trip::trusting();
    for _ in 0..Invite::MAX_LIVE_PER_GROUP {
        create(&trip)
            .execute(trip.alice.id, trip.id, &for_anyone())
            .await
            .unwrap();
    }
    let result = create(&trip)
        .execute(trip.alice.id, trip.id, &for_anyone())
        .await;
    assert!(matches!(result, Err(GroupError::TooManyInvites)));
}
