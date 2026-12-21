//! Unit tests for the server's limit of groups per user.

use domain::{Currency, GroupId, GroupPermissions, Name};
use uuid::Uuid;

use super::*;
use crate::testing::{InMemoryGroupRepository, user};

fn new_group(id: Option<GroupId>) -> NewGroup {
    NewGroup {
        id,
        owner_member: None,
        name: Name::parse("Trip").unwrap(),
        base_currency: Currency::from_code("EUR").unwrap(),
        permissions: GroupPermissions::default(),
        categories: Vec::new(),
    }
}

fn two_groups() -> Limits {
    Limits {
        groups_per_user: Some(2),
        ..Limits::default()
    }
}

#[tokio::test]
async fn nobody_creates_more_groups_than_the_server_allows() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let alice = user(1, "Alice");
    let create = CreateGroup::new(
        groups.clone(),
        two_groups(),
        std::sync::Arc::new(crate::testing::category_templates()),
    );
    create
        .execute(&alice, &new_group(None), false)
        .await
        .unwrap();
    create
        .execute(&alice, &new_group(None), false)
        .await
        .unwrap();

    let result = create.execute(&alice, &new_group(None), false).await;
    assert!(
        matches!(result, Err(GroupError::TooManyGroups)),
        "{result:?}"
    );
    // Others still may.
    create
        .execute(&user(2, "Bob"), &new_group(None), false)
        .await
        .unwrap();
    // Without a limit there is none.
    CreateGroup::new(
        groups,
        Limits::default(),
        std::sync::Arc::new(crate::testing::category_templates()),
    )
    .execute(&alice, &new_group(None), false)
    .await
    .unwrap();
}

#[tokio::test]
async fn uploading_a_group_again_is_no_new_group() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let alice = user(1, "Alice");
    let create = CreateGroup::new(
        groups,
        two_groups(),
        std::sync::Arc::new(crate::testing::category_templates()),
    );
    let offline = new_group(Some(GroupId::from_uuid(Uuid::from_u128(42))));
    create
        .execute(&alice, &new_group(None), false)
        .await
        .unwrap();
    create.execute(&alice, &offline, false).await.unwrap();

    // The second upload of the same group answers as before.
    let result = create.execute(&alice, &offline, false).await;
    assert!(matches!(result, Err(GroupError::IdTaken)), "{result:?}");
}

#[tokio::test]
async fn new_groups_get_the_hosts_categories_in_the_creators_language() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let create = CreateGroup::new(
        groups.clone(),
        Limits::default(),
        Arc::new(crate::testing::category_templates()),
    );
    let mut alice = user(1, "Alice");
    alice.locale = "de-CH".to_owned();
    let created = create
        .execute(&alice, &new_group(None), false)
        .await
        .unwrap();
    let categories = crate::ports::CategoryRepository::list(&*groups, created.group.id)
        .await
        .unwrap();
    let names: Vec<String> = categories
        .iter()
        .map(|category| match &category.kind {
            domain::CategoryKind::Custom { name, .. } => name.to_string(),
            domain::CategoryKind::BuiltIn { key } => key.clone(),
        })
        .collect();
    assert_eq!(names, ["Lebensmittel", "Sonstiges"]);
    // Nobody created them.
    assert!(
        categories
            .iter()
            .all(|category| category.created_by.is_none())
    );
}
