//! Unit tests for creating and reading groups.

use std::sync::Arc;

use domain::{Currency, GroupPermissions, Name, Role};

use super::*;
use crate::ports::NewGroup;
use crate::testing::{InMemoryGroupRepository, user};
use crate::use_cases::{CreateGroup, DeleteGroup, Limits};

fn trip() -> NewGroup {
    NewGroup {
        id: None,
        owner_member: None,
        name: Name::parse("Trip").unwrap(),
        base_currency: Currency::from_code("EUR").unwrap(),
        permissions: GroupPermissions::default(),
        categories: Vec::new(),
    }
}

#[tokio::test]
async fn the_creator_becomes_the_only_owner() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let alice = user(1, "Alice");
    let created = CreateGroup::new(
        groups.clone(),
        Limits::default(),
        std::sync::Arc::new(crate::testing::category_templates()),
    )
    .execute(&alice, &trip(), false)
    .await
    .unwrap();
    assert_eq!(created.group.name.as_str(), "Trip");
    assert_eq!(created.group.version, 1);
    assert_eq!(created.members.len(), 1);
    let me = &created.members[0];
    assert_eq!(me.id, created.me);
    assert_eq!(me.user, Some(alice.id));
    assert_eq!(me.display_name, "Alice");
    assert_eq!(me.role, Role::Owner);

    let read = GetGroup::new(groups)
        .execute(alice.id, created.group.id)
        .await
        .unwrap();
    assert_eq!(read, created);
}

#[tokio::test]
async fn strangers_cannot_see_a_group() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let created = CreateGroup::new(
        groups.clone(),
        Limits::default(),
        std::sync::Arc::new(crate::testing::category_templates()),
    )
    .execute(&user(1, "Alice"), &trip(), false)
    .await
    .unwrap();
    let result = GetGroup::new(groups)
        .execute(user(2, "Mallory").id, created.group.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn deleted_groups_are_gone() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let alice = user(1, "Alice");
    let created = CreateGroup::new(
        groups.clone(),
        Limits::default(),
        std::sync::Arc::new(crate::testing::category_templates()),
    )
    .execute(&alice, &trip(), false)
    .await
    .unwrap();
    DeleteGroup::new(groups.clone())
        .execute(alice.id, created.group.id, 1)
        .await
        .unwrap();
    let result = GetGroup::new(groups)
        .execute(alice.id, created.group.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn removed_members_show_while_they_are_in_expenses() {
    let trip = crate::testing::Trip::trusting();
    let get = GetGroup::new(trip.groups.clone());
    let lunch = domain::ExpenseDetails {
        split: domain::Split::Equal(vec![trip.alice_member.id, trip.bob_member.id]),
        ..trip.dinner()
    };
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    trip.record(&trip.alice, &lunch).await;
    for member in [&trip.bob_member, &trip.carol] {
        crate::use_cases::RemoveMember::new(trip.groups.clone())
            .execute(trip.alice.id, trip.id, member.id, 1)
            .await
            .unwrap();
    }
    let details = get.execute(trip.alice.id, trip.id).await.unwrap();
    assert_eq!(details.members, std::slice::from_ref(&trip.alice_member));
    let removed: Vec<_> = details.removed_members.iter().map(|m| m.id).collect();
    assert_eq!(removed, [trip.bob_member.id, trip.carol.id]);

    // Once dinner is deleted, only lunch keeps Bob.
    crate::use_cases::DeleteExpense::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, dinner.id, 1)
        .await
        .unwrap();
    let details = get.execute(trip.alice.id, trip.id).await.unwrap();
    let removed: Vec<_> = details.removed_members.iter().map(|m| m.id).collect();
    assert_eq!(removed, [trip.bob_member.id]);
}
