//! Unit tests for changing a group's settings.

use super::*;
use crate::testing::Trip;
use crate::use_cases::GetGroup;

fn rename(version: i64) -> GroupUpdate {
    GroupUpdate {
        version,
        name: Some(Name::parse("Rome").unwrap()),
        base_currency: None,
        permissions: None,
        ai_access: None,
    }
}

#[tokio::test]
async fn owners_change_name_currency_and_permissions() {
    let trip = Trip::trusting();
    let strict = GroupPermissions {
        members_can_invite: false,
        members_can_manage_members: false,
        members_can_edit_all_entries: false,
        // Only `GroupUpdate::ai_access` changes it.
        ai_access: AgentAccess::DEFAULT,
    };
    let update = GroupUpdate {
        version: 1,
        name: Some(Name::parse("Rome").unwrap()),
        base_currency: Some(Currency::from_code("CHF").unwrap()),
        permissions: Some(strict),
        ai_access: None,
    };
    let details = UpdateGroup::new(trip.groups.clone())
        .execute(trip.alice.id, trip.id, update)
        .await
        .unwrap();
    assert_eq!(details.group.name.as_str(), "Rome");
    assert_eq!(details.group.base_currency.code(), "CHF");
    assert_eq!(details.group.permissions, strict);
    assert_eq!(details.group.version, 2);
    assert_eq!(details.me, trip.alice_member.id);
    assert_eq!(details.members.len(), 3);

    let stored = GetGroup::new(trip.groups)
        .execute(trip.alice.id, trip.id)
        .await
        .unwrap();
    assert_eq!(stored.group, details.group);
}

#[tokio::test]
async fn members_cannot_change_settings() {
    let trip = Trip::trusting();
    let result = UpdateGroup::new(trip.groups)
        .execute(trip.bob.id, trip.id, rename(1))
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let trip = Trip::trusting();
    let result = UpdateGroup::new(trip.groups)
        .execute(trip.mallory.id, trip.id, rename(1))
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn an_outdated_version_conflicts() {
    let trip = Trip::trusting();
    let update = UpdateGroup::new(trip.groups);
    update
        .execute(trip.alice.id, trip.id, rename(1))
        .await
        .unwrap();
    let result = update.execute(trip.alice.id, trip.id, rename(1)).await;
    assert!(matches!(result, Err(GroupError::VersionConflict)));
}

#[tokio::test]
async fn the_base_currency_is_fixed_once_there_are_entries() {
    let trip = Trip::trusting();
    trip.groups.add_entries(trip.id);
    let update = UpdateGroup::new(trip.groups);
    let to_chf = GroupUpdate {
        version: 1,
        name: None,
        base_currency: Some(Currency::from_code("CHF").unwrap()),
        permissions: None,
        ai_access: None,
    };
    let result = update.execute(trip.alice.id, trip.id, to_chf).await;
    assert!(matches!(result, Err(GroupError::HasEntries)));

    // Everything else still changes.
    let renamed = update
        .execute(trip.alice.id, trip.id, rename(1))
        .await
        .unwrap();
    assert_eq!(renamed.group.name.as_str(), "Rome");
}

#[tokio::test]
async fn an_empty_change_writes_nothing() {
    let trip = Trip::trusting();
    let unchanged = GroupUpdate {
        version: 1,
        name: Some(Name::parse("Trip").unwrap()),
        base_currency: None,
        permissions: None,
        ai_access: None,
    };
    let details = UpdateGroup::new(trip.groups)
        .execute(trip.alice.id, trip.id, unchanged)
        .await
        .unwrap();
    assert_eq!(details.group.version, 1);
}

#[tokio::test]
async fn owners_limit_ai_agents_and_permissions_keep_it() {
    let trip = Trip::trusting();
    let update = UpdateGroup::new(trip.groups.clone());
    let closed = update
        .execute(
            trip.alice.id,
            trip.id,
            GroupUpdate {
                ai_access: Some(AgentAccess::None),
                ..rename(1)
            },
        )
        .await
        .unwrap();
    assert_eq!(closed.group.permissions.ai_access, AgentAccess::None);

    // A client that doesn't know the setting sends the permissions
    // without it; the group stays closed.
    let stricter = update
        .execute(
            trip.alice.id,
            trip.id,
            GroupUpdate {
                version: 2,
                name: None,
                base_currency: None,
                permissions: Some(GroupPermissions {
                    members_can_invite: false,
                    ..GroupPermissions::default()
                }),
                ai_access: None,
            },
        )
        .await
        .unwrap();
    assert!(!stricter.group.permissions.members_can_invite);
    assert_eq!(stricter.group.permissions.ai_access, AgentAccess::None);

    let result = update
        .execute(
            trip.bob.id,
            trip.id,
            GroupUpdate {
                version: 3,
                name: None,
                base_currency: None,
                permissions: None,
                ai_access: Some(AgentAccess::EditAll),
            },
        )
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}
