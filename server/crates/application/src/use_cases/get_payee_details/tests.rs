//! Unit tests for reading payment details (ADR 0011).

use domain::{Iban, PayPalMe};

use super::*;
use crate::testing::{InMemoryPayees, Trip};
use crate::use_cases::{RemoveMember, UpdatePayeeDetails};

fn alices() -> PayeeDetails {
    PayeeDetails::new(
        Some(PayPalMe::parse("AliceA1").unwrap()),
        Some(Iban::parse("DE89370400440532013000").unwrap()),
        None,
        None,
    )
    .unwrap()
}

async fn setup() -> (Trip, GetPayeeDetails) {
    let trip = Trip::trusting();
    let payees = Arc::new(InMemoryPayees::default());
    UpdatePayeeDetails::new(payees.clone())
        .execute(trip.alice.id, alices())
        .await
        .unwrap();
    let get = GetPayeeDetails::new(trip.groups.clone(), payees);
    (trip, get)
}

#[tokio::test]
async fn members_see_a_co_members_details() {
    let (trip, get) = setup().await;
    let seen = get
        .of_member(trip.bob.id, trip.id, trip.alice_member.id)
        .await
        .unwrap();
    assert_eq!(seen, alices());
    assert_eq!(get.own(trip.alice.id).await.unwrap(), alices());
    assert!(get.own(trip.bob.id).await.unwrap().is_empty());
}

#[tokio::test]
async fn nobody_else_learns_anything() {
    let (trip, get) = setup().await;
    for (user, member) in [
        // Not a member of the group.
        (trip.mallory.id, trip.alice_member.id),
        // A placeholder, and a member without details.
        (trip.bob.id, trip.carol.id),
        (trip.alice.id, trip.bob_member.id),
    ] {
        assert!(matches!(
            get.of_member(user, trip.id, member).await,
            Err(GroupError::NotFound)
        ));
    }
}

#[tokio::test]
async fn a_member_who_left_shares_nothing_and_sees_nothing() {
    let (trip, get) = setup().await;
    RemoveMember::new(trip.groups.clone())
        .execute(
            trip.bob.id,
            trip.id,
            trip.bob_member.id,
            trip.bob_member.version,
        )
        .await
        .unwrap();
    assert!(matches!(
        get.of_member(trip.bob.id, trip.id, trip.alice_member.id)
            .await,
        Err(GroupError::NotFound)
    ));
}
