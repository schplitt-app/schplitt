//! Unit tests for adding placeholders.

use super::*;
use crate::testing::Trip;

fn dave() -> Name {
    Name::parse("Dave").unwrap()
}

#[tokio::test]
async fn members_add_placeholders_in_a_trusting_group() {
    let trip = Trip::trusting();
    let dave = AddPlaceholder::new(trip.groups)
        .execute(trip.bob.id, trip.id, None, &dave())
        .await
        .unwrap();
    assert_eq!(dave.display_name, "Dave");
    assert!(dave.is_placeholder());
    assert!(!dave.is_owner());
}

#[tokio::test]
async fn only_owners_add_placeholders_in_a_strict_group() {
    let trip = Trip::strict();
    let add = AddPlaceholder::new(trip.groups);
    let result = add.execute(trip.bob.id, trip.id, None, &dave()).await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
    assert!(
        add.execute(trip.alice.id, trip.id, None, &dave())
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let trip = Trip::trusting();
    let result = AddPlaceholder::new(trip.groups)
        .execute(trip.mallory.id, trip.id, None, &dave())
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn a_full_group_takes_no_more_placeholders() {
    let trip = Trip::trusting();
    let add = AddPlaceholder::new(trip.groups.clone());
    let mut count = trip.groups.group_now(trip.id).members.len();
    while count < domain::Group::MAX_MEMBERS {
        add.execute(trip.alice.id, trip.id, None, &dave())
            .await
            .unwrap();
        count += 1;
    }
    let result = add.execute(trip.alice.id, trip.id, None, &dave()).await;
    assert!(matches!(result, Err(GroupError::GroupFull)));
}
