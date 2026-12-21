//! Unit tests for listing categories.

use domain::{CategoryKind, CategoryName};

use super::*;
use crate::testing::{GROCERIES, OTHER, Trip};
use crate::use_cases::AddCategory;

#[tokio::test]
async fn lists_built_in_categories_then_the_groups_own_by_name() {
    let trip = Trip::trusting();
    let add = AddCategory::new(trip.groups.clone(), trip.groups.clone());
    for name in ["Ski pass", "fuel"] {
        add.execute(
            trip.bob.id,
            trip.id,
            None,
            &CategoryName::parse(name).unwrap(),
            None,
        )
        .await
        .unwrap();
    }

    let categories = ListCategories::new(trip.groups.clone(), trip.groups)
        .execute(trip.bob.id, trip.id)
        .await
        .unwrap();
    let ids: Vec<_> = categories
        .iter()
        .take(2)
        .map(|category| category.id)
        .collect();
    assert_eq!(ids, [GROCERIES, OTHER]);
    let names: Vec<_> = categories
        .iter()
        .filter_map(|category| match &category.kind {
            CategoryKind::Custom { name, .. } => Some(name.as_str()),
            CategoryKind::BuiltIn { .. } => None,
        })
        .collect();
    assert_eq!(names, ["fuel", "Ski pass"]);
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let trip = Trip::trusting();
    let result = ListCategories::new(trip.groups.clone(), trip.groups)
        .execute(trip.mallory.id, trip.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
