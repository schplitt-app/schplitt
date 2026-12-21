//! Unit tests for deleting categories.

use domain::{CategoryName, GroupPermissions};

use super::*;
use crate::testing::{OTHER, Trip};
use crate::use_cases::{AddCategory, ListCategories};

async fn fuel_by(trip: &Trip, user: UserId) -> CategoryId {
    AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(
            user,
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
        )
        .await
        .unwrap()
        .id
}

fn delete(trip: &Trip) -> DeleteCategory {
    DeleteCategory::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn deleted_categories_disappear_and_free_their_name() {
    let trip = Trip::trusting();
    let fuel = fuel_by(&trip, trip.bob.id).await;
    delete(&trip)
        .execute(trip.alice.id, trip.id, fuel, 1)
        .await
        .unwrap();

    let categories = ListCategories::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.bob.id, trip.id)
        .await
        .unwrap();
    assert!(categories.iter().all(|category| category.id != fuel));
    let again = delete(&trip).execute(trip.alice.id, trip.id, fuel, 2).await;
    assert!(matches!(again, Err(GroupError::NotFound)));
    assert_ne!(fuel_by(&trip, trip.bob.id).await, fuel);
}

#[tokio::test]
async fn in_a_strict_group_members_only_delete_their_own() {
    let trip = Trip::new(GroupPermissions {
        members_can_edit_all_entries: false,
        ..GroupPermissions::default()
    });
    let alices = fuel_by(&trip, trip.alice.id).await;
    let result = delete(&trip).execute(trip.bob.id, trip.id, alices, 1).await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    delete(&trip)
        .execute(trip.alice.id, trip.id, alices, 1)
        .await
        .unwrap();

    let bobs = fuel_by(&trip, trip.bob.id).await;
    assert!(
        delete(&trip)
            .execute(trip.bob.id, trip.id, bobs, 1)
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn a_group_deletes_built_in_categories_for_itself() {
    let trip = Trip::trusting();
    // Deleting it again, and from any version, succeeds.
    for version in [1, 2] {
        delete(&trip)
            .execute(trip.bob.id, trip.id, OTHER, version)
            .await
            .unwrap();
    }
    let categories = trip.groups.list(trip.id).await.unwrap();
    assert!(categories.iter().all(|category| category.id != OTHER));

    let strict = Trip::strict();
    let member = delete(&strict)
        .execute(strict.bob.id, strict.id, OTHER, 1)
        .await;
    assert!(matches!(member, Err(GroupError::Forbidden)));
    delete(&strict)
        .execute(strict.alice.id, strict.id, OTHER, 1)
        .await
        .unwrap();
}

#[tokio::test]
async fn refuses_outdated_versions() {
    let trip = Trip::trusting();
    let fuel = fuel_by(&trip, trip.bob.id).await;
    let outdated = delete(&trip).execute(trip.bob.id, trip.id, fuel, 3).await;
    assert!(matches!(outdated, Err(GroupError::VersionConflict)));
}
