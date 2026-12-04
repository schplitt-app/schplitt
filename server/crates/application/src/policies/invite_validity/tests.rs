//! Unit tests for when invites work.

use domain::{
    Currency, Group, GroupId, GroupPermissions, InviteId, MaxUses, MemberId, Name, Role, UserId,
};
use uuid::Uuid;

use super::*;

const OWNER: u128 = 1;
const MEMBER: u128 = 2;
const CAROL: u128 = 3;
const DAVE: u128 = 4;

fn member(n: u128, role: Role, linked: bool) -> Member {
    Member {
        id: MemberId::from_uuid(Uuid::from_u128(100 + n)),
        user: linked.then(|| UserId::from_uuid(Uuid::from_u128(n))),
        display_name: format!("Member {n}"),
        role,
        version: 1,
    }
}

fn group(members_can_invite: bool) -> GroupWithMembers {
    GroupWithMembers {
        group: Group {
            id: GroupId::from_uuid(Uuid::from_u128(9)),
            name: Name::parse("Trip").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions {
                members_can_invite,
                ..GroupPermissions::default()
            },
            version: 1,
        },
        members: vec![
            member(OWNER, Role::Owner, true),
            member(MEMBER, Role::Member, true),
            member(CAROL, Role::Member, false),
            // Dave was a placeholder; a user took it over.
            member(DAVE, Role::Member, true),
        ],
    }
}

fn invite(creator: Option<u128>, placeholder: Option<u128>) -> Invite {
    Invite {
        id: InviteId::from_uuid(Uuid::from_u128(77)),
        group: GroupId::from_uuid(Uuid::from_u128(9)),
        created_by: creator.map(|n| UserId::from_uuid(Uuid::from_u128(n))),
        placeholder: placeholder.map(|n| MemberId::from_uuid(Uuid::from_u128(100 + n))),
        max_uses: placeholder.map(|_| MaxUses::ONCE),
        uses: 0,
        created_at: chrono::DateTime::UNIX_EPOCH,
        expires_at: chrono::DateTime::UNIX_EPOCH,
    }
}

#[test]
fn invites_of_members_work_while_members_may_invite() {
    assert!(invite_is_valid(&invite(Some(MEMBER), None), &group(true)));
    assert!(!invite_is_valid(&invite(Some(MEMBER), None), &group(false)));
}

#[test]
fn invites_of_owners_always_work() {
    assert!(invite_is_valid(&invite(Some(OWNER), None), &group(false)));
}

#[test]
fn invites_stop_working_when_their_creator_leaves() {
    let mut group = group(true);
    group
        .members
        .retain(|member| member.user != Some(UserId::from_uuid(Uuid::from_u128(MEMBER))));
    assert!(!invite_is_valid(&invite(Some(MEMBER), None), &group));
    // The creator's account was deleted.
    assert!(!invite_is_valid(&invite(None, None), &group));
}

#[test]
fn personal_invites_need_their_placeholder() {
    let group = group(true);
    assert!(invite_is_valid(&invite(Some(OWNER), Some(CAROL)), &group));
    // Taken over by a user.
    assert!(!invite_is_valid(&invite(Some(OWNER), Some(DAVE)), &group));
    // Removed.
    assert!(!invite_is_valid(&invite(Some(OWNER), Some(42)), &group));
}

#[test]
fn personal_invites_of_members_need_managing_members() {
    let mut group = group(true);
    group.group.permissions.members_can_manage_members = false;
    assert!(!invite_is_valid(&invite(Some(MEMBER), Some(CAROL)), &group));
    assert!(invite_is_valid(&invite(Some(MEMBER), None), &group));
    assert!(invite_is_valid(&invite(Some(OWNER), Some(CAROL)), &group));
}
