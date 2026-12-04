use domain::{Currency, Name};

use super::*;
use crate::testing::{InMemoryProfiles, user};

fn usd() -> Currency {
    Currency::from_code("USD").unwrap()
}

#[tokio::test]
async fn changes_name_and_default_currency() {
    let profiles = Arc::new(InMemoryProfiles::default());
    profiles.insert(user(1, "Alice"));
    let changed = UpdateProfile::new(profiles.clone())
        .execute(
            user(1, "Alice"),
            ProfileUpdate {
                display_name: Some(Name::parse("Ali").unwrap()),
                default_currency: Some(usd()),
            },
        )
        .await
        .unwrap();
    assert_eq!(changed.display_name, "Ali");
    assert_eq!(changed.default_currency, usd());
    assert_eq!(profiles.get(changed.id), Some(changed));
}

#[tokio::test]
async fn keeps_what_the_update_leaves_out() {
    let profiles = Arc::new(InMemoryProfiles::default());
    profiles.insert(user(1, "Alice"));
    let changed = UpdateProfile::new(profiles)
        .execute(
            user(1, "Alice"),
            ProfileUpdate {
                default_currency: Some(usd()),
                ..ProfileUpdate::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(changed.display_name, "Alice");
    assert_eq!(changed.default_currency, usd());
}

#[tokio::test]
async fn writes_nothing_without_a_change() {
    // An empty store would answer a write with "no such user".
    let profiles = Arc::new(InMemoryProfiles::default());
    let unchanged = UpdateProfile::new(profiles)
        .execute(
            user(1, "Alice"),
            ProfileUpdate {
                display_name: Some(Name::parse(" Alice ").unwrap()),
                default_currency: Some(Currency::from_code("EUR").unwrap()),
            },
        )
        .await
        .unwrap();
    assert_eq!(unchanged, user(1, "Alice"));
}

#[tokio::test]
async fn a_missing_user_is_a_storage_error() {
    let profiles = Arc::new(InMemoryProfiles::default());
    let result = UpdateProfile::new(profiles)
        .execute(
            user(1, "Alice"),
            ProfileUpdate {
                display_name: Some(Name::parse("Ali").unwrap()),
                ..ProfileUpdate::default()
            },
        )
        .await;
    assert!(result.is_err());
}
