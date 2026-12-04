//! Unit tests for deleting payments.

use super::*;
use crate::testing::Trip;
use crate::use_cases::GetPayment;

fn delete(trip: &Trip) -> DeletePayment {
    DeletePayment::new(trip.groups.clone(), trip.groups.clone())
}

#[tokio::test]
async fn deleted_payments_are_gone() {
    let trip = Trip::trusting();
    let paid = trip.pay(&trip.alice, &trip.transfer()).await;
    delete(&trip)
        .execute(trip.bob.id, trip.id, paid.id, 1)
        .await
        .unwrap();
    let found = GetPayment::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, paid.id)
        .await;
    assert!(matches!(found, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn in_a_strict_group_others_cannot_delete_it() {
    let trip = Trip::strict();
    let carols = domain::PaymentDetails {
        from: trip.carol.id,
        ..trip.transfer()
    };
    let paid = trip.pay(&trip.alice, &carols).await;
    let result = delete(&trip)
        .execute(trip.bob.id, trip.id, paid.id, 1)
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));
}
