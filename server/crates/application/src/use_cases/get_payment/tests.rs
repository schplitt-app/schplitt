//! Unit tests for reading one payment.

use super::*;
use crate::testing::Trip;

#[tokio::test]
async fn members_read_payments_strangers_do_not() {
    let trip = Trip::trusting();
    let paid = trip.pay(&trip.alice, &trip.transfer()).await;
    let get = GetPayment::new(trip.groups.clone(), trip.groups.clone());
    assert_eq!(
        get.execute(trip.bob.id, trip.id, paid.id).await.unwrap(),
        paid
    );
    let stranger = get.execute(trip.mallory.id, trip.id, paid.id).await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));
}
