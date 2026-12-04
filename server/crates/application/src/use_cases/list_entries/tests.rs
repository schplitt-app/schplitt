//! Unit tests for listing expenses and payments together.

use chrono::NaiveDate;
use domain::{
    CategoryFilter, Entry, ExpenseDetails, ExpenseTitle, Note, Payers, PaymentDetails, SearchText,
};

use super::*;
use crate::testing::{GROCERIES, Trip};

fn list(trip: &Trip) -> ListEntries {
    ListEntries::new(trip.groups.clone(), trip.groups.clone())
}

fn day(day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 11, day).unwrap()
}

fn spent_on(trip: &Trip, on: u32) -> ExpenseDetails {
    ExpenseDetails {
        spent_on: day(on),
        ..trip.dinner()
    }
}

fn paid_on(trip: &Trip, on: u32) -> PaymentDetails {
    PaymentDetails {
        paid_on: day(on),
        ..trip.transfer()
    }
}

async fn ids(trip: &Trip, filter: &EntryFilter) -> Vec<Uuid> {
    list(trip)
        .execute(trip.bob.id, trip.id, filter, None, PageSize::default())
        .await
        .unwrap()
        .items
        .iter()
        .map(Entry::id)
        .collect()
}

#[tokio::test]
async fn expenses_and_payments_share_one_order_and_cursor() {
    let trip = Trip::trusting();
    let first = trip.record(&trip.alice, &spent_on(&trip, 1)).await;
    let third = trip.pay(&trip.alice, &paid_on(&trip, 3)).await;
    let second_a = trip.record(&trip.alice, &spent_on(&trip, 2)).await;
    let second_b = trip.pay(&trip.alice, &paid_on(&trip, 2)).await;

    let size = PageSize::new(2).unwrap();
    let filter = EntryFilter::default();
    let page = list(&trip)
        .execute(trip.bob.id, trip.id, &filter, None, size)
        .await
        .unwrap();
    let ids: Vec<_> = page.items.iter().map(Entry::id).collect();
    // On the same day, the later ID comes first, whatever the kind.
    assert_eq!(ids, [third.id.as_uuid(), second_b.id.as_uuid()]);

    let page = list(&trip)
        .execute(trip.bob.id, trip.id, &filter, page.next, size)
        .await
        .unwrap();
    let ids: Vec<_> = page.items.iter().map(Entry::id).collect();
    assert_eq!(ids, [second_a.id.as_uuid(), first.id.as_uuid()]);
    assert_eq!(page.next, None);
}

#[tokio::test]
async fn filters_narrow_the_list() {
    let trip = Trip::trusting();
    let groceries = trip
        .record(
            &trip.alice,
            &ExpenseDetails {
                title: ExpenseTitle::parse("Market").unwrap(),
                category: Some(GROCERIES),
                spent_on: day(3),
                payers: Payers::one(trip.bob_member.id, trip.dinner().amount).unwrap(),
                split: domain::Split::Equal(vec![trip.bob_member.id]),
                ..trip.dinner()
            },
        )
        .await;
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let payment = trip
        .pay(
            &trip.alice,
            &PaymentDetails {
                note: Note::parse("Cash for the market").unwrap(),
                ..trip.transfer()
            },
        )
        .await;

    let all = ids(&trip, &EntryFilter::default()).await;
    assert_eq!(
        all,
        [
            groceries.id.as_uuid(),
            payment.id.as_uuid(),
            dinner.id.as_uuid()
        ]
    );

    let market = EntryFilter {
        text: SearchText::parse("MARKET").unwrap(),
        ..EntryFilter::default()
    };
    assert_eq!(
        ids(&trip, &market).await,
        [groceries.id.as_uuid(), payment.id.as_uuid()]
    );

    let food = EntryFilter {
        category: CategoryFilter::Only(GROCERIES),
        ..EntryFilter::default()
    };
    assert_eq!(ids(&trip, &food).await, [groceries.id.as_uuid()]);

    let carol = EntryFilter {
        member: Some(trip.carol.id),
        ..EntryFilter::default()
    };
    assert_eq!(ids(&trip, &carol).await, [dinner.id.as_uuid()]);

    let early = EntryFilter {
        period: domain::Period::new(None, Some(day(2))).unwrap(),
        ..EntryFilter::default()
    };
    assert_eq!(
        ids(&trip, &early).await,
        [payment.id.as_uuid(), dinner.id.as_uuid()]
    );
}

#[tokio::test]
async fn strangers_find_no_group() {
    let trip = Trip::trusting();
    let result = list(&trip)
        .execute(
            trip.mallory.id,
            trip.id,
            &EntryFilter::default(),
            None,
            PageSize::default(),
        )
        .await;
    assert!(matches!(result, Err(GroupError::NotFound)));
}
