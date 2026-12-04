//! Unit tests for changing payments.

use domain::Money;

use super::*;
use crate::testing::Trip;

fn update(trip: &Trip) -> UpdatePayment {
    UpdatePayment::new(trip.groups.clone(), trip.groups.clone(), trip.rates.clone())
}

fn more(trip: &Trip) -> PaymentDetails {
    PaymentDetails {
        amount: Money::new(4_000, trip.transfer().amount.currency()),
        ..trip.transfer()
    }
}

#[tokio::test]
async fn replaces_the_payment_and_counts_the_version_up() {
    let trip = Trip::trusting();
    let paid = trip.pay(&trip.alice, &trip.transfer()).await;
    let changed = update(&trip)
        .execute(trip.bob.id, trip.id, paid.id, 1, &more(&trip))
        .await
        .unwrap();
    assert_eq!(changed.base_amount.minor(), 4_000);
    assert_eq!(changed.version, 2);
    let outdated = update(&trip)
        .execute(trip.bob.id, trip.id, paid.id, 1, &more(&trip))
        .await;
    assert!(matches!(outdated, Err(GroupError::VersionConflict)));
}

#[tokio::test]
async fn in_a_strict_group_the_recorder_sender_and_receiver_change_it() {
    let trip = Trip::strict();
    // Alice records that Carol paid Alice: Bob is not involved.
    let carols = PaymentDetails {
        from: trip.carol.id,
        ..trip.transfer()
    };
    let paid = trip.pay(&trip.alice, &carols).await;
    let result = update(&trip)
        .execute(trip.bob.id, trip.id, paid.id, 1, &carols)
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));

    // Bob sends the transfer that Alice recorded.
    let bobs = trip.pay(&trip.alice, &trip.transfer()).await;
    assert!(
        update(&trip)
            .execute(trip.bob.id, trip.id, bobs.id, 1, &more(&trip))
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn strangers_and_other_groups_find_nothing() {
    let trip = Trip::trusting();
    let paid = trip.pay(&trip.alice, &trip.transfer()).await;
    let stranger = update(&trip)
        .execute(trip.mallory.id, trip.id, paid.id, 1, &more(&trip))
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));
    let other = Trip::trusting();
    let elsewhere = update(&other)
        .execute(other.alice.id, other.id, paid.id, 1, &more(&other))
        .await;
    assert!(matches!(elsewhere, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn without_a_rate_the_payment_gets_the_ecb_rate() {
    use domain::{Currency, RateSnapshot, RateSource, parse_rate};

    let trip = Trip::trusting();
    let paid = trip.pay(&trip.alice, &trip.transfer()).await;
    let yen = PaymentDetails {
        amount: Money::new(5_000, Currency::from_code("JPY").unwrap()),
        ..trip.transfer()
    };
    let changed = update(&trip)
        .execute(trip.alice.id, trip.id, paid.id, 1, &yen)
        .await
        .unwrap();
    // 1 / 175.68 € per yen.
    assert_eq!(
        changed.details.rate,
        Some(RateSnapshot {
            value: parse_rate("0.0056921676").unwrap(),
            source: RateSource::Ecb,
        })
    );
    assert_eq!(changed.base_amount.minor(), 2_846);
}
