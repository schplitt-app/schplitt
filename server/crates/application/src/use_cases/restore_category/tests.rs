//! Unit tests for restoring built-in categories.

use domain::CategoryName;

use super::*;
use crate::testing::{OTHER, Trip};
use crate::use_cases::{AddCategory, DeleteCategory};

fn delete(trip: &Trip) -> DeleteCategory {
    DeleteCategory::new(trip.groups.clone(), trip.groups.clone())
}

fn restore(trip: &Trip) -> RestoreCategory {
    RestoreCategory::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn brings_back_a_deleted_built_in_category() {
    let trip = Trip::trusting();
    delete(&trip)
        .execute(trip.alice.id, trip.id, OTHER, 1)
        .await
        .unwrap();
    // Sent twice, it stays restored.
    for _ in 0..2 {
        let category = restore(&trip)
            .execute(trip.bob.id, trip.id, OTHER)
            .await
            .unwrap();
        assert_eq!(category.id, OTHER);
    }
    let found = CategoryRepository::find(&*trip.groups, trip.id, OTHER).await;
    assert!(found.unwrap().is_some());
}

#[tokio::test]
async fn the_groups_own_categories_do_not_come_back() {
    let trip = Trip::trusting();
    let fuel = AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(
            trip.alice.id,
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
        )
        .await
        .unwrap();
    let result = restore(&trip)
        .execute(trip.alice.id, trip.id, fuel.id)
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn needs_the_right_to_edit_all_entries() {
    let trip = Trip::strict();
    let member = restore(&trip).execute(trip.bob.id, trip.id, OTHER).await;
    assert!(matches!(member, Err(GroupError::Forbidden)));
}
