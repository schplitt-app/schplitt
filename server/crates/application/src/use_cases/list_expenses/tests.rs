//! Unit tests for listing expenses.

use chrono::NaiveDate;
use domain::ExpenseDetails;

use super::*;
use crate::ports::PageSize;
use crate::testing::Trip;

fn list(trip: &Trip) -> ListExpenses {
    ListExpenses::new(trip.groups.clone(), trip.groups.clone())
}

fn on(trip: &Trip, day: u32) -> ExpenseDetails {
    ExpenseDetails {
        spent_on: NaiveDate::from_ymd_opt(2026, 11, day).unwrap(),
        ..trip.dinner()
    }
}

#[tokio::test]
async fn pages_run_from_the_newest_expense() {
    let trip = Trip::trusting();
    let first = trip.record(&trip.alice, &on(&trip, 1)).await;
    let third = trip.record(&trip.alice, &on(&trip, 3)).await;
    let second_a = trip.record(&trip.alice, &on(&trip, 2)).await;
    let second_b = trip.record(&trip.alice, &on(&trip, 2)).await;

    let page = list(&trip)
        .execute(trip.bob.id, trip.id, None, PageSize::new(2).unwrap())
        .await
        .unwrap();
    let ids: Vec<_> = page.items.iter().map(|expense| expense.id).collect();
    // On the same day, the later ID comes first.
    assert_eq!(ids, [third.id, second_b.id]);
    let next = page.next.unwrap();

    let page = list(&trip)
        .execute(trip.bob.id, trip.id, Some(next), PageSize::new(2).unwrap())
        .await
        .unwrap();
    let ids: Vec<_> = page.items.iter().map(|expense| expense.id).collect();
    assert_eq!(ids, [second_a.id, first.id]);
    assert_eq!(page.next, None);
}

#[test]
fn page_sizes_stay_within_the_limits() {
    assert_eq!(PageSize::new(0), None);
    assert_eq!(PageSize::new(1).map(PageSize::get), Some(1));
    assert_eq!(PageSize::new(200).map(PageSize::get), Some(200));
    assert_eq!(PageSize::new(201), None);
    assert_eq!(PageSize::default().get(), 50);
}

#[tokio::test]
async fn strangers_find_no_group() {
    let trip = Trip::trusting();
    let result = list(&trip)
        .execute(trip.mallory.id, trip.id, None, PageSize::default())
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
