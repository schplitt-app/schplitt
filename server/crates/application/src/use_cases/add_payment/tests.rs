//! Unit tests for recording payments.

use domain::{Currency, EntryError, MemberId, Money, RateSnapshot, RateSource, parse_rate};
use uuid::Uuid;

use super::*;
use crate::ports::GroupRepository;
use crate::testing::Trip;

fn add(trip: &Trip) -> AddPayment {
    AddPayment::new(trip.groups.clone(), trip.groups.clone(), trip.rates.clone())
}

#[tokio::test]
async fn records_the_payment_in_the_base_currency() {
    let trip = Trip::trusting();
    let payment = add(&trip)
        .execute(trip.alice.id, trip.id, None, &trip.transfer())
        .await
        .unwrap();
    assert_eq!(payment.details, trip.transfer());
    assert_eq!(payment.base_amount.minor(), 3_000);
    assert_eq!(payment.created_by, Some(trip.alice_member.id));
    assert_eq!(payment.version, 1);
}

#[tokio::test]
async fn in_a_strict_group_members_record_payments_of_others() {
    let trip = Trip::strict();
    // Bob records that Carol paid Alice.
    let carols = PaymentDetails {
        from: trip.carol.id,
        ..trip.transfer()
    };
    assert!(
        add(&trip)
            .execute(trip.bob.id, trip.id, None, &carols)
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn removed_members_may_still_settle() {
    let trip = Trip::trusting();
    trip.groups
        .remove_member(trip.id, trip.bob_member.id, 1, trip.alice.id)
        .await
        .unwrap();
    assert!(
        add(&trip)
            .execute(trip.alice.id, trip.id, None, &trip.transfer())
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn refuses_strangers_unknown_members_and_self_payments() {
    let trip = Trip::trusting();
    let stranger = add(&trip)
        .execute(trip.mallory.id, trip.id, None, &trip.transfer())
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    let unknown = PaymentDetails {
        from: MemberId::from_uuid(Uuid::from_u128(999)),
        ..trip.transfer()
    };
    let result = add(&trip)
        .execute(trip.alice.id, trip.id, None, &unknown)
        .await;
    assert!(matches!(result, Err(GroupError::UnknownMember)));

    let to_self = PaymentDetails {
        to: trip.bob_member.id,
        ..trip.transfer()
    };
    let result = add(&trip)
        .execute(trip.alice.id, trip.id, None, &to_self)
        .await;
    assert!(matches!(
        result,
        Err(GroupError::InvalidEntry(EntryError::SameMember))
    ));
}

#[tokio::test]
async fn payments_lock_the_base_currency() {
    let trip = Trip::trusting();
    trip.pay(&trip.alice, &trip.transfer()).await;
    let mut group = trip.groups.group_now(trip.id).group;
    group.base_currency = Currency::from_code("CHF").unwrap();
    let result = GroupRepository::update(trip.groups.as_ref(), &group, trip.alice.id).await;
    assert!(matches!(result, Err(crate::ports::WriteError::HasEntries)));
}

#[tokio::test]
async fn without_a_rate_a_foreign_payment_gets_the_ecb_rate_of_its_day() {
    let trip = Trip::trusting();
    // Paid on Monday, before the ECB published; Friday's rates apply.
    let pounds = PaymentDetails {
        amount: Money::new(3_000, Currency::from_code("GBP").unwrap()),
        ..trip.transfer()
    };
    let payment = add(&trip)
        .execute(trip.alice.id, trip.id, None, &pounds)
        .await
        .unwrap();
    // 1 / 0.8338 € per pound.
    assert_eq!(
        payment.details.rate,
        Some(RateSnapshot {
            value: parse_rate("1.1993283761").unwrap(),
            source: RateSource::Ecb,
        })
    );
    assert_eq!(payment.base_amount.minor(), 3_598);
}

#[tokio::test]
async fn without_an_ecb_rate_foreign_payments_need_one() {
    let trip = Trip::trusting();
    let dong = PaymentDetails {
        amount: Money::new(3_000, Currency::from_code("VND").unwrap()),
        ..trip.transfer()
    };
    let result = add(&trip)
        .execute(trip.alice.id, trip.id, None, &dong)
        .await;
    assert!(matches!(
        result,
        Err(GroupError::InvalidEntry(EntryError::RateRequired))
    ));
}
