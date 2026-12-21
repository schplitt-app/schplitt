//! Unit tests for renaming placeholders and changing roles.

use domain::GroupPermissions;

use super::*;
use crate::ports::NewGroup;
use crate::testing::Trip;

fn rename(version: i64, name: &str) -> MemberUpdate {
    MemberUpdate {
        version,
        display_name: Some(Name::parse(name).unwrap()),
        role: None,
    }
}

fn make(role: Role, version: i64) -> MemberUpdate {
    MemberUpdate {
        version,
        display_name: None,
        role: Some(role),
    }
}

#[tokio::test]
async fn renames_placeholders() {
    let trip = Trip::trusting();
    let carol = UpdateMember::new(trip.groups)
        .execute(trip.bob.id, trip.id, trip.carol.id, rename(1, "Caroline"))
        .await
        .unwrap();
    assert_eq!(carol.display_name, "Caroline");
    assert_eq!(carol.version, 2);
}

#[tokio::test]
async fn users_keep_the_name_from_their_account() {
    let trip = Trip::trusting();
    let result = UpdateMember::new(trip.groups)
        .execute(
            trip.alice.id,
            trip.id,
            trip.bob_member.id,
            rename(1, "Robert"),
        )
        .await;
    assert!(matches!(result, Err(GroupError::NotAPlaceholder)));
}

#[tokio::test]
async fn strict_groups_let_only_owners_rename() {
    let trip = Trip::strict();
    let update = UpdateMember::new(trip.groups);
    let result = update
        .execute(trip.bob.id, trip.id, trip.carol.id, rename(1, "Caroline"))
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    assert!(
        update
            .execute(trip.alice.id, trip.id, trip.carol.id, rename(1, "Caroline"))
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn owners_promote_and_demote_users() {
    let trip = Trip::trusting();
    let update = UpdateMember::new(trip.groups);
    let bob = update
        .execute(
            trip.alice.id,
            trip.id,
            trip.bob_member.id,
            make(Role::Owner, 1),
        )
        .await
        .unwrap();
    assert_eq!(bob.role, Role::Owner);
    // With Bob as a second owner, Alice may step down.
    let alice = update
        .execute(
            trip.alice.id,
            trip.id,
            trip.alice_member.id,
            make(Role::Member, 1),
        )
        .await
        .unwrap();
    assert_eq!(alice.role, Role::Member);
}

#[tokio::test]
async fn members_cannot_change_roles() {
    let trip = Trip::trusting();
    let result = UpdateMember::new(trip.groups)
        .execute(
            trip.bob.id,
            trip.id,
            trip.bob_member.id,
            make(Role::Owner, 1),
        )
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}

#[tokio::test]
async fn placeholders_cannot_own_the_group() {
    let trip = Trip::trusting();
    let result = UpdateMember::new(trip.groups)
        .execute(trip.alice.id, trip.id, trip.carol.id, make(Role::Owner, 1))
        .await;
    assert!(matches!(result, Err(GroupError::PlaceholderCannotOwn)));
}

#[tokio::test]
async fn the_last_owner_cannot_step_down() {
    let trip = Trip::trusting();
    let result = UpdateMember::new(trip.groups)
        .execute(
            trip.alice.id,
            trip.id,
            trip.alice_member.id,
            make(Role::Member, 1),
        )
        .await;
    assert!(matches!(result, Err(GroupError::LastOwner)));
}

#[tokio::test]
async fn an_outdated_version_conflicts() {
    let trip = Trip::trusting();
    let result = UpdateMember::new(trip.groups)
        .execute(trip.bob.id, trip.id, trip.carol.id, rename(5, "Caroline"))
        .await;
    assert!(matches!(result, Err(GroupError::VersionConflict)));
}

#[tokio::test]
async fn an_empty_change_writes_nothing() {
    let trip = Trip::trusting();
    let bob = UpdateMember::new(trip.groups)
        .execute(
            trip.alice.id,
            trip.id,
            trip.bob_member.id,
            make(Role::Member, 1),
        )
        .await
        .unwrap();
    assert_eq!(bob.version, 1);
}

#[tokio::test]
async fn members_of_other_groups_are_not_found() {
    let trip = Trip::trusting();
    let flat = trip.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Flat").unwrap(),
            base_currency: trip.alice.default_currency,
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &trip.mallory,
    );
    let dave = trip.groups.add_placeholder_now(flat.group.id, "Dave");
    let result = UpdateMember::new(trip.groups)
        .execute(trip.alice.id, trip.id, dave.id, rename(1, "David"))
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn an_outdated_version_conflicts_before_the_rules_are_checked() {
    let trip = Trip::trusting();
    let result = UpdateMember::new(trip.groups)
        .execute(trip.alice.id, trip.id, trip.carol.id, make(Role::Owner, 5))
        .await;
    assert!(matches!(result, Err(GroupError::VersionConflict)));
}
