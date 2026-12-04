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
    let create = CreateGroup::new(groups.clone(), two_groups());
    create.execute(&alice, &new_group(None)).await.unwrap();
    create.execute(&alice, &new_group(None)).await.unwrap();

    let result = create.execute(&alice, &new_group(None)).await;
    assert!(
        matches!(result, Err(GroupError::TooManyGroups)),
        "{result:?}"
    );
    // Others still may.
    create
        .execute(&user(2, "Bob"), &new_group(None))
        .await
        .unwrap();
    // Without a limit there is none.
    CreateGroup::new(groups, Limits::default())
        .execute(&alice, &new_group(None))
        .await
        .unwrap();
}

#[tokio::test]
async fn uploading_a_group_again_is_no_new_group() {
    let groups = Arc::new(InMemoryGroupRepository::default());
    let alice = user(1, "Alice");
    let create = CreateGroup::new(groups, two_groups());
    let offline = new_group(Some(GroupId::from_uuid(Uuid::from_u128(42))));
    create.execute(&alice, &new_group(None)).await.unwrap();
    create.execute(&alice, &offline).await.unwrap();

    // The second upload of the same group answers as before.
    let result = create.execute(&alice, &offline).await;
    assert!(matches!(result, Err(GroupError::IdTaken)), "{result:?}");
}
