//! Unit tests for listing a user's groups.

use std::sync::Arc;

use domain::{Currency, GroupPermissions, Name, Role};

use super::*;
use crate::ports::NewGroup;
use crate::testing::{InMemoryGroupRepository, user};
use crate::use_cases::{CreateGroup, Limits};

fn named(name: &str) -> NewGroup {
    NewGroup {
        id: None,
        owner_member: None,
        name: Name::parse(name).unwrap(),
        base_currency: Currency::from_code("EUR").unwrap(),
        permissions: GroupPermissions::default(),
        categories: Vec::new(),
    }
}

#[tokio::test]
async fn lists_the_users_groups_by_name_with_their_role() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let alice = user(1, "Alice");
    let bob = user(2, "Bob");
    let create = CreateGroup::new(
        groups.clone(),
        Limits::default(),
        std::sync::Arc::new(crate::testing::category_templates()),
    );
    create.execute(&alice, &named("Trip"), false).await.unwrap();
    let flat = create.execute(&bob, &named("Flat"), false).await.unwrap();
    create
        .execute(&bob, &named("Not Alice's"), false)
        .await
        .unwrap();
    groups.add_user(flat.group.id, &alice, Role::Member);

    let listed = ListGroups::new(groups).execute(alice.id).await.unwrap();
    let names: Vec<(&str, Role)> = listed
        .iter()
        .map(|summary| (summary.group.name.as_str(), summary.role))
        .collect();
    assert_eq!(names, [("Flat", Role::Member), ("Trip", Role::Owner)]);
}
