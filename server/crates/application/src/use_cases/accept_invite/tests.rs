//! Unit tests for accepting invites.

use domain::{Currency, GroupPermissions, InviteLifetime, MaxUses, Name, NewInvite, Role};

use super::*;
use crate::ports::{CreatedInvite, GroupRepository, NewGroup};
use crate::testing::{Trip, user};

fn invite(trip: &Trip, new: NewInvite) -> CreatedInvite {
    trip.groups.invite_now(trip.id, &new, &trip.alice)
}

fn for_anyone() -> NewInvite {
    NewInvite::for_anyone(InviteLifetime::default(), None)
}

fn for_carol(trip: &Trip) -> NewInvite {
    NewInvite::for_placeholder(InviteLifetime::default(), trip.carol.id)
}

fn accept(trip: &Trip) -> AcceptInvite {
    accept_with(trip, Limits::default())
}

fn accept_with(trip: &Trip, limits: Limits) -> AcceptInvite {
    AcceptInvite::new(trip.groups.clone(), trip.groups.clone(), limits)
}

#[tokio::test]
async fn new_users_join_as_members() {
    let trip = Trip::trusting();
    let created = invite(&trip, for_anyone());
    let joined = accept(&trip)
        .execute(&trip.mallory, created.token.as_str())
        .await
        .unwrap();
    assert!(joined.joined);
    assert_eq!(joined.group, trip.id);

    let group = trip.groups.group_now(trip.id);
    let mallory = group.member_of_user(trip.mallory.id).unwrap();
    assert_eq!(mallory.id, joined.member);
    assert_eq!(mallory.role, Role::Member);
    assert_eq!(mallory.display_name, "Mallory");
    assert_eq!(trip.groups.stored_invite(created.invite.id).uses, 1);
}

#[tokio::test]
async fn members_who_accept_again_keep_their_member() {
    let trip = Trip::trusting();
    let created = invite(&trip, for_anyone());
    let again = accept(&trip)
        .execute(&trip.bob, created.token.as_str())
        .await
        .unwrap();
    assert_eq!(
        again,
        Membership {
            group: trip.id,
            member: trip.bob_member.id,
            joined: false,
        }
    );
    assert_eq!(trip.groups.stored_invite(created.invite.id).uses, 0);
}

#[tokio::test]
async fn members_who_left_get_their_member_back_as_members() {
    let trip = Trip::trusting();
    // Bob is an owner when he leaves; he comes back as a member.
    let bob = trip
        .groups
        .update_member(
            trip.id,
            &domain::Member {
                role: Role::Owner,
                ..trip.bob_member.clone()
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    trip.groups
        .remove_member(trip.id, bob.id, bob.version, trip.bob.id)
        .await
        .unwrap();
    let created = invite(&trip, for_anyone());
    let joined = accept(&trip)
        .execute(&trip.bob, created.token.as_str())
        .await
        .unwrap();
    assert_eq!(joined.member, trip.bob_member.id);
    let group = trip.groups.group_now(trip.id);
    assert_eq!(group.member(bob.id).unwrap().role, Role::Member);
}

#[tokio::test]
async fn invites_are_used_up() {
    let trip = Trip::trusting();
    let created = invite(
        &trip,
        NewInvite::for_anyone(InviteLifetime::default(), Some(MaxUses::ONCE)),
    );
    accept(&trip)
        .execute(&trip.mallory, created.token.as_str())
        .await
        .unwrap();
    let result = accept(&trip)
        .execute(&user(5, "Erin"), created.token.as_str())
        .await;
    assert!(matches!(result, Err(InviteError::Invalid)));
}

#[tokio::test]
async fn personal_invites_make_the_user_the_placeholder() {
    let trip = Trip::trusting();
    let created = invite(&trip, for_carol(&trip));
    let carol = user(6, "Carol Smith");
    let joined = accept(&trip)
        .execute(&carol, created.token.as_str())
        .await
        .unwrap();
    assert_eq!(joined.member, trip.carol.id);
    let group = trip.groups.group_now(trip.id);
    let member = group.member(trip.carol.id).unwrap();
    assert_eq!(member.user, Some(carol.id));
    assert_eq!(member.display_name, "Carol Smith");
    // Used once.
    let result = accept(&trip)
        .execute(&trip.mallory, created.token.as_str())
        .await;
    assert!(matches!(result, Err(InviteError::Invalid)));
}

#[tokio::test]
async fn members_cannot_become_a_placeholder() {
    let trip = Trip::trusting();
    let created = invite(&trip, for_carol(&trip));
    let result = accept(&trip)
        .execute(&trip.bob, created.token.as_str())
        .await;
    assert!(matches!(result, Err(InviteError::AlreadyMember)));

    // Nor can members who left.
    trip.groups
        .remove_member(trip.id, trip.bob_member.id, 1, trip.bob.id)
        .await
        .unwrap();
    let result = accept(&trip)
        .execute(&trip.bob, created.token.as_str())
        .await;
    assert!(matches!(result, Err(InviteError::AlreadyMember)));
    assert_eq!(trip.groups.stored_invite(created.invite.id).uses, 0);
}

#[tokio::test]
async fn invalid_invites_let_nobody_join() {
    let trip = Trip::trusting();
    let result = accept(&trip).execute(&trip.mallory, "no-such-token").await;
    assert!(matches!(result, Err(InviteError::Invalid)));
    let group = trip.groups.group_now(trip.id);
    assert!(group.member_of_user(trip.mallory.id).is_none());
}

/// Fills the group with placeholders up to its limit.
async fn fill(trip: &Trip) {
    let name = domain::Name::parse("Extra").unwrap();
    let mut count = trip.groups.group_now(trip.id).members.len();
    while count < domain::Group::MAX_MEMBERS {
        trip.groups
            .add_placeholder(trip.id, None, &name, trip.alice.id)
            .await
            .unwrap();
        count += 1;
    }
}

#[tokio::test]
async fn nobody_joins_a_full_group() {
    let trip = Trip::trusting();
    let created = invite(&trip, for_anyone());
    fill(&trip).await;
    let result = accept(&trip)
        .execute(&trip.mallory, created.token.as_str())
        .await;
    assert!(matches!(result, Err(InviteError::GroupFull)));
    // Members accepting again keep their member.
    assert!(
        accept(&trip)
            .execute(&trip.bob, created.token.as_str())
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn personal_invites_work_in_a_full_group() {
    let trip = Trip::trusting();
    let created = invite(&trip, for_carol(&trip));
    fill(&trip).await;
    assert!(
        accept(&trip)
            .execute(&trip.mallory, created.token.as_str())
            .await
            .is_ok()
    );
}

/// Alice and Bob have accounts, Carol is a placeholder.
fn two_accounts() -> Limits {
    Limits {
        members_with_account: 2,
        ..Limits::default()
    }
}

#[tokio::test]
async fn only_members_with_an_account_count_towards_the_servers_limit() {
    let trip = Trip::trusting();
    let anyone = invite(&trip, for_anyone());
    let carol = invite(&trip, for_carol(&trip));
    for token in [&anyone.token, &carol.token] {
        let result = accept_with(&trip, two_accounts())
            .execute(&trip.mallory, token.as_str())
            .await;
        assert!(matches!(result, Err(InviteError::GroupFull)), "{result:?}");
    }

    // Placeholders do not count: with room for three accounts, Mallory
    // joins a group of many placeholders.
    fill(&trip).await;
    let roomy = Limits {
        members_with_account: 3,
        ..Limits::default()
    };
    let result = accept_with(&trip, roomy)
        .execute(&trip.mallory, carol.token.as_str())
        .await;
    assert!(result.is_ok(), "{result:?}");
}

#[tokio::test]
async fn nobody_joins_beyond_the_servers_limit_of_groups() {
    let trip = Trip::trusting();
    let first = invite(&trip, for_anyone());
    let second_group = GroupRepository::create(
        trip.groups.as_ref(),
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Ski").unwrap(),
            base_currency: Currency::from_code("CHF").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &trip.alice,
    )
    .await
    .unwrap();
    let second = trip
        .groups
        .invite_now(second_group.group.id, &for_anyone(), &trip.alice);
    let one_group = Limits {
        groups_per_user: Some(1),
        ..Limits::default()
    };

    accept_with(&trip, one_group)
        .execute(&trip.mallory, first.token.as_str())
        .await
        .unwrap();
    // Accepting again is no new group.
    accept_with(&trip, one_group)
        .execute(&trip.mallory, first.token.as_str())
        .await
        .unwrap();
    let result = accept_with(&trip, one_group)
        .execute(&trip.mallory, second.token.as_str())
        .await;
    assert!(
        matches!(result, Err(InviteError::TooManyGroups)),
        "{result:?}"
    );
}
