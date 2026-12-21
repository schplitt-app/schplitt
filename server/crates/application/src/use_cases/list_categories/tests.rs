//! Unit tests for listing categories.

use domain::{CategoryKind, CategoryName};

use super::*;
use crate::testing::{GROCERIES, Trip};
use crate::use_cases::AddCategory;

#[tokio::test]
async fn lists_the_groups_categories_by_name() {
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
    let names: Vec<_> = categories
        .iter()
        .filter_map(|category| match &category.kind {
            CategoryKind::Custom { name, .. } => Some(name.as_str()),
            CategoryKind::BuiltIn { .. } => None,
        })
        .collect();
    // Those the group started with among the others.
    assert_eq!(names, ["fuel", "Groceries", "Other", "Ski pass"]);
    assert_eq!(categories[1].id, GROCERIES);
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let trip = Trip::trusting();
    let result = ListCategories::new(trip.groups.clone(), trip.groups)
        .execute(trip.mallory.id, trip.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
