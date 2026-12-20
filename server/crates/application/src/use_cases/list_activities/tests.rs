//! Unit tests for reading a group's activity log.

use std::sync::Arc;

use chrono::{TimeZone, Utc};
use domain::{Activity, ActivityEvent, CategorySnapshot, GroupId, Snapshot};

use super::*;
use crate::testing::{InMemoryActivities, Trip};

fn renamed(id: i64) -> Activity {
    Activity {
        id,
        at: Utc.with_ymd_and_hms(2026, 11, 21, 12, 0, 0).unwrap(),
        actor: None,
        agent: None,
        event: ActivityEvent::Changed,
        object: uuid::Uuid::from_u128(1),
        before: None,
        after: Snapshot::Category(CategorySnapshot::Custom {
            name: format!("Name {id}"),
        }),
    }
}

fn setup() -> (Trip, Arc<InMemoryActivities>, ListActivities) {
    let trip = Trip::trusting();
    let activities = Arc::new(InMemoryActivities::default());
    for id in 1..=3 {
        activities.add(trip.id, renamed(id));
    }
    activities.add(GroupId::from(uuid::Uuid::from_u128(99)), renamed(4));
    let list = ListActivities::new(trip.groups.clone(), activities.clone());
    (trip, activities, list)
}

#[tokio::test]
async fn members_read_the_log_newest_first_page_by_page() {
    let (trip, _, list) = setup();
    let size = PageSize::new(2).unwrap();
    let first = list
        .execute(trip.bob.id, trip.id, None, size)
        .await
        .unwrap();
    let ids: Vec<_> = first.items.iter().map(|a| a.id).collect();
    assert_eq!(ids, [3, 2]);
    assert_eq!(first.next, Some(2));

    let second = list
        .execute(trip.bob.id, trip.id, first.next, size)
        .await
        .unwrap();
    let ids: Vec<_> = second.items.iter().map(|a| a.id).collect();
    assert_eq!(ids, [1]);
    assert_eq!(second.next, None);
}

#[tokio::test]
async fn strangers_do_not_find_the_group() {
    let (trip, _, list) = setup();
    let result = list
        .execute(trip.mallory.id, trip.id, None, PageSize::default())
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
