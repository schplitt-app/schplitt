//! Unit tests for listing payments.

use chrono::NaiveDate;
use domain::PaymentDetails;

use super::*;
use crate::testing::Trip;

#[tokio::test]
async fn pages_run_from_the_newest_payment() {
    let trip = Trip::trusting();
    let on = |day| PaymentDetails {
        paid_on: NaiveDate::from_ymd_opt(2026, 11, day).unwrap(),
        ..trip.transfer()
    };
    let first = trip.pay(&trip.alice, &on(1)).await;
    let third = trip.pay(&trip.alice, &on(3)).await;
    let second = trip.pay(&trip.alice, &on(2)).await;
    let list = ListPayments::new(trip.groups.clone(), trip.groups.clone());

    let size = PageSize::new(2).unwrap();
    let page = list
        .execute(trip.bob.id, trip.id, None, size)
        .await
        .unwrap();
    let ids: Vec<_> = page.items.iter().map(|payment| payment.id).collect();
    assert_eq!(ids, [third.id, second.id]);
    let page = list
        .execute(trip.bob.id, trip.id, page.next, size)
        .await
        .unwrap();
    let ids: Vec<_> = page.items.iter().map(|payment| payment.id).collect();
    assert_eq!(ids, [first.id]);
    assert_eq!(page.next, None);

    let stranger = list
        .execute(trip.mallory.id, trip.id, None, PageSize::default())
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));
}
