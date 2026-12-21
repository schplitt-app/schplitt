//! Unit tests for renaming categories.

use domain::{Currency, GroupPermissions, Name};

use super::*;
use crate::ports::NewGroup;
use crate::testing::{GROCERIES, Trip};
use crate::use_cases::AddCategory;

fn name(name: &str) -> CategoryName {
    CategoryName::parse(name).unwrap()
}

/// Bob adds "Fuel" to the trip.
async fn bobs_fuel(trip: &Trip) -> Category {
    AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.bob.id, trip.id, None, &name("Fuel"), None)
        .await
        .unwrap()
}

fn rename(trip: &Trip) -> RenameCategory {
    RenameCategory::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn renames_and_counts_the_version_up() {
    let trip = Trip::trusting();
    let fuel = bobs_fuel(&trip).await;
    let petrol = rename(&trip)
        .execute(trip.alice.id, trip.id, fuel.id, 1, &name("Petrol"), None)
        .await
        .unwrap();
    assert_eq!(
        petrol.kind,
        CategoryKind::Custom {
            name: name("Petrol"),
            icon: None
        }
    );
    assert_eq!(petrol.version, 2);
}

#[tokio::test]
async fn the_same_name_changes_nothing() {
    let trip = Trip::trusting();
    let fuel = bobs_fuel(&trip).await;
    let same = rename(&trip)
        .execute(trip.bob.id, trip.id, fuel.id, 1, &name("Fuel"), None)
        .await
        .unwrap();
    assert_eq!(same, fuel);
}

#[tokio::test]
async fn a_new_case_is_no_other_name() {
    let trip = Trip::trusting();
    let fuel = bobs_fuel(&trip).await;
    let renamed = rename(&trip)
        .execute(trip.bob.id, trip.id, fuel.id, 1, &name("FUEL"), None)
        .await
        .unwrap();
    assert_eq!(renamed.version, 2);
}

#[tokio::test]
async fn in_a_strict_group_only_owners_and_creators_rename() {
    let trip = Trip::new(GroupPermissions {
        members_can_edit_all_entries: false,
        ..GroupPermissions::default()
    });
    let alices = AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, None, &name("Tolls"), None)
        .await
        .unwrap();
    let result = rename(&trip)
        .execute(
            trip.bob.id,
            trip.id,
            alices.id,
            1,
            &name("Road tolls"),
            None,
        )
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));

    let fuel = bobs_fuel(&trip).await;
    let bob = rename(&trip)
        .execute(trip.bob.id, trip.id, fuel.id, 1, &name("Petrol"), None)
        .await
        .unwrap();
    let alice = rename(&trip)
        .execute(
            trip.alice.id,
            trip.id,
            fuel.id,
            bob.version,
            &name("Diesel"),
            None,
        )
        .await;
    assert!(alice.is_ok());
}

#[tokio::test]
async fn categories_the_group_started_with_are_renamed_like_any() {
    let trip = Trip::strict();
    let member = rename(&trip)
        .execute(trip.bob.id, trip.id, GROCERIES, 1, &name("Food"), None)
        .await;
    assert!(matches!(member, Err(GroupError::Forbidden)));
    let renamed = rename(&trip)
        .execute(trip.alice.id, trip.id, GROCERIES, 1, &name("Food"), None)
        .await
        .unwrap();
    assert_eq!(renamed.version, 2);
}

#[tokio::test]
async fn refuses_outdated_versions_and_taken_names() {
    let trip = Trip::trusting();
    let fuel = bobs_fuel(&trip).await;
    AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.bob.id, trip.id, None, &name("Tolls"), None)
        .await
        .unwrap();

    let outdated = rename(&trip)
        .execute(trip.bob.id, trip.id, fuel.id, 2, &name("Petrol"), None)
        .await;
    assert!(matches!(outdated, Err(GroupError::VersionConflict)));
    let taken = rename(&trip)
        .execute(trip.bob.id, trip.id, fuel.id, 1, &name("tolls"), None)
        .await;
    assert!(matches!(taken, Err(GroupError::CategoryNameTaken)));
}

#[tokio::test]
async fn strangers_find_neither_group_nor_category() {
    let trip = Trip::trusting();
    let fuel = bobs_fuel(&trip).await;
    let stranger = rename(&trip)
        .execute(trip.mallory.id, trip.id, fuel.id, 1, &name("Petrol"), None)
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    // Alice's other group does not have the trip's category.
    let flat = trip.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Flat").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &trip.alice,
    );
    let elsewhere = rename(&trip)
        .execute(
            trip.alice.id,
            flat.group.id,
            fuel.id,
            1,
            &name("Petrol"),
            None,
        )
        .await;
    assert!(matches!(elsewhere, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn the_icon_changes_only_when_given() {
    let trip = Trip::trusting();
    let ski = CategoryIcon::parse("ski").unwrap();
    let fuel = AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.bob.id, trip.id, None, &name("Fuel"), Some(&ski))
        .await
        .unwrap();
    let rename = RenameCategory::new(trip.groups.clone(), trip.groups.clone());
    // An older app renames without one: the icon stays.
    let renamed = rename
        .execute(trip.bob.id, trip.id, fuel.id, 1, &name("Petrol"), None)
        .await
        .unwrap();
    assert_eq!(
        renamed.kind,
        CategoryKind::Custom {
            name: name("Petrol"),
            icon: Some(ski.clone())
        }
    );
    // The same icon again changes nothing.
    let same = rename
        .execute(
            trip.bob.id,
            trip.id,
            fuel.id,
            2,
            &name("Petrol"),
            Some(&ski),
        )
        .await
        .unwrap();
    assert_eq!(same.version, 2);
    let fuel_icon = CategoryIcon::parse("fuel").unwrap();
    let changed = rename
        .execute(
            trip.bob.id,
            trip.id,
            fuel.id,
            2,
            &name("Petrol"),
            Some(&fuel_icon),
        )
        .await
        .unwrap();
    assert_eq!(changed.version, 3);
    assert!(
        matches!(changed.kind, CategoryKind::Custom { icon: Some(icon), .. } if icon == fuel_icon)
    );
}
