//! Unit tests for recording expenses.

use std::sync::atomic::Ordering;

use chrono::NaiveDate;
use domain::{
    CategoryName, Currency, EntryError, GroupPermissions, MemberId, Money, Payers, RateSnapshot,
    RateSource, Split, parse_rate,
};
use uuid::Uuid;

use super::*;
use crate::ports::GroupRepository;
use crate::testing::{GROCERIES, Trip};
use crate::use_cases::{AddCategory, DeleteCategory};

fn add(trip: &Trip) -> AddExpense {
    AddExpense::new(trip.groups.clone(), trip.groups.clone(), trip.rates.clone())
}

#[tokio::test]
async fn records_the_expense_with_its_shares() {
    let trip = Trip::trusting();
    let expense = add(&trip)
        .execute(trip.bob.id, trip.id, None, &trip.dinner())
        .await
        .unwrap();
    assert_eq!(expense.details, trip.dinner());
    assert_eq!(expense.created_by, Some(trip.bob_member.id));
    assert_eq!(expense.version, 1);
    assert_eq!(expense.amounts.base_amount.minor(), 9_000);
    assert!(
        expense
            .amounts
            .shares
            .iter()
            .all(|share| share.amount.minor() == 3_000 && share.base_amount.minor() == 3_000)
    );
}

#[tokio::test]
async fn in_a_strict_group_members_record_what_others_paid() {
    let trip = Trip::strict();
    let expense = add(&trip)
        .execute(trip.bob.id, trip.id, None, &trip.dinner())
        .await
        .unwrap();
    assert_eq!(
        expense.details.payers.members().collect::<Vec<_>>(),
        [trip.alice_member.id]
    );
}

#[tokio::test]
async fn strangers_find_no_group() {
    let trip = Trip::trusting();
    let result = add(&trip)
        .execute(trip.mallory.id, trip.id, None, &trip.dinner())
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn only_current_members_pay_and_share() {
    let trip = Trip::trusting();
    trip.groups
        .remove_member(trip.id, trip.carol.id, 1, trip.alice.id)
        .await
        .unwrap();
    let removed_participant = add(&trip)
        .execute(trip.alice.id, trip.id, None, &trip.dinner())
        .await;
    assert!(matches!(
        removed_participant,
        Err(GroupError::UnknownMember)
    ));

    let stranger = MemberId::from_uuid(Uuid::from_u128(999));
    let unknown_payer = ExpenseDetails {
        payers: Payers::new([(trip.alice_member.id, 4_000), (stranger, 5_000)]).unwrap(),
        split: Split::Equal(vec![trip.alice_member.id]),
        ..trip.dinner()
    };
    let result = add(&trip)
        .execute(trip.alice.id, trip.id, None, &unknown_payer)
        .await;
    assert!(matches!(result, Err(GroupError::UnknownMember)));
}

#[tokio::test]
async fn categories_must_be_available_in_the_group() {
    let trip = Trip::trusting();
    let groceries = ExpenseDetails {
        category: Some(GROCERIES),
        ..trip.dinner()
    };
    assert!(
        add(&trip)
            .execute(trip.alice.id, trip.id, None, &groceries)
            .await
            .is_ok()
    );

    let fuel = AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(
            trip.alice.id,
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
        )
        .await
        .unwrap();
    DeleteCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, fuel.id, 1)
        .await
        .unwrap();
    let deleted = ExpenseDetails {
        category: Some(fuel.id),
        ..trip.dinner()
    };
    let result = add(&trip)
        .execute(trip.alice.id, trip.id, None, &deleted)
        .await;
    assert!(matches!(result, Err(GroupError::UnknownCategory)));
}

fn dollars(trip: &Trip) -> ExpenseDetails {
    ExpenseDetails {
        ..trip.dinner_of(Money::new(10_000, Currency::from_code("USD").unwrap()))
    }
}

#[tokio::test]
async fn without_a_rate_a_foreign_expense_gets_the_ecb_rate_of_its_day() {
    let trip = Trip::trusting();
    // Spent on Sunday, so Friday's rates apply: 1 / 1.1172 € per dollar.
    let expense = add(&trip)
        .execute(trip.alice.id, trip.id, None, &dollars(&trip))
        .await
        .unwrap();
    assert_eq!(
        expense.details.rate,
        Some(RateSnapshot {
            value: parse_rate("0.8950948801").unwrap(),
            source: RateSource::Ecb,
        })
    );
    assert_eq!(expense.amounts.base_amount.minor(), 8_951);
}

#[tokio::test]
async fn an_entered_rate_wins_over_the_ecb_rate() {
    let trip = Trip::trusting();
    let entered = RateSnapshot {
        value: parse_rate("0.9").unwrap(),
        source: RateSource::Manual,
    };
    let details = ExpenseDetails {
        rate: Some(entered),
        ..dollars(&trip)
    };
    let expense = add(&trip)
        .execute(trip.alice.id, trip.id, None, &details)
        .await
        .unwrap();
    assert_eq!(expense.details.rate, Some(entered));
    assert_eq!(expense.amounts.base_amount.minor(), 9_000);
}

#[tokio::test]
async fn without_an_ecb_rate_foreign_currencies_need_one() {
    let trip = Trip::trusting();
    let dong = ExpenseDetails {
        ..trip.dinner_of(Money::new(10_000, Currency::from_code("VND").unwrap()))
    };
    // The only rates are Friday's, more than six days after this.
    let long_before = ExpenseDetails {
        spent_on: NaiveDate::from_ymd_opt(2026, 10, 20).unwrap(),
        ..dollars(&trip)
    };
    for details in [dong, long_before] {
        let result = add(&trip)
            .execute(trip.alice.id, trip.id, None, &details)
            .await;
        assert!(matches!(
            result,
            Err(GroupError::InvalidEntry(EntryError::RateRequired))
        ));
    }
}

#[tokio::test]
async fn a_failing_rate_lookup_fails_the_expense() {
    let trip = Trip::trusting();
    trip.rates.broken.store(true, Ordering::SeqCst);
    let result = add(&trip)
        .execute(trip.alice.id, trip.id, None, &dollars(&trip))
        .await;
    assert!(matches!(result, Err(GroupError::Storage(_))));
    // An expense in the base currency needs no rate.
    add(&trip)
        .execute(trip.alice.id, trip.id, None, &trip.dinner())
        .await
        .unwrap();
}

#[tokio::test]
async fn expenses_lock_the_base_currency() {
    let trip = Trip::new(GroupPermissions::default());
    trip.record(&trip.alice, &trip.dinner()).await;
    let mut group = trip.groups.group_now(trip.id).group;
    group.base_currency = Currency::from_code("CHF").unwrap();
    let result = GroupRepository::update(trip.groups.as_ref(), &group, trip.alice.id).await;
    assert!(matches!(result, Err(crate::ports::WriteError::HasEntries)));
}
