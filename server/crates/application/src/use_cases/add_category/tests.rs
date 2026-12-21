//! Unit tests for adding categories.

use domain::CategoryKind;

use super::*;
use crate::testing::Trip;

fn name(name: &str) -> CategoryName {
    CategoryName::parse(name).unwrap()
}

#[tokio::test]
async fn every_member_adds_categories_even_in_a_strict_group() {
    let trip = Trip::strict();
    let fuel = AddCategory::new(trip.groups.clone(), trip.groups)
        .execute(trip.bob.id, trip.id, None, &name("Fuel"), None)
        .await
        .unwrap();
    assert_eq!(
        fuel.kind,
        CategoryKind::Custom {
            name: name("Fuel"),
            icon: None
        }
    );
    assert_eq!(fuel.created_by, Some(trip.bob_member.id));
    assert_eq!(fuel.version, 1);
}

#[tokio::test]
async fn names_differ_in_more_than_case() {
    let trip = Trip::trusting();
    let add = AddCategory::new(trip.groups.clone(), trip.groups);
    add.execute(trip.bob.id, trip.id, None, &name("Fuel"), None)
        .await
        .unwrap();
    let result = add
        .execute(trip.alice.id, trip.id, None, &name("FUEL"), None)
        .await;
    assert!(matches!(result, Err(GroupError::CategoryNameTaken)));
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let trip = Trip::trusting();
    let result = AddCategory::new(trip.groups.clone(), trip.groups)
        .execute(trip.mallory.id, trip.id, None, &name("Fuel"), None)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
