//! Unit tests for changing expenses.

use domain::{ExpenseTitle, Payers, Split};

use super::*;
use crate::ports::GroupRepository;
use crate::testing::Trip;

fn update(trip: &Trip) -> UpdateExpense {
    UpdateExpense::new(trip.groups.clone(), trip.groups.clone(), trip.rates.clone())
}

fn lunch(trip: &Trip) -> ExpenseDetails {
    ExpenseDetails {
        title: ExpenseTitle::parse("Lunch").unwrap(),
        split: Split::Equal(vec![trip.alice_member.id, trip.bob_member.id]),
        ..trip.dinner()
    }
}

#[tokio::test]
async fn replaces_the_expense_and_counts_the_version_up() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let lunch = update(&trip)
        .execute(trip.bob.id, trip.id, dinner.id, 1, &lunch(&trip))
        .await
        .unwrap();
    assert_eq!(lunch.details, self::lunch(&trip));
    assert_eq!(lunch.version, 2);
    assert_eq!(lunch.amounts.shares.len(), 2);
    // The member who recorded it stays.
    assert_eq!(lunch.created_by, Some(trip.alice_member.id));
}

#[tokio::test]
async fn in_a_strict_group_members_change_what_they_recorded_or_paid() {
    let trip = Trip::strict();
    let alices = trip.record(&trip.alice, &trip.dinner()).await;
    let result = update(&trip)
        .execute(trip.bob.id, trip.id, alices.id, 1, &lunch(&trip))
        .await;
    assert!(matches!(result, Err(GroupError::Forbidden)));

    // Recorded by Bob, paid by Alice.
    let recorded = trip.record(&trip.bob, &trip.dinner()).await;
    assert!(
        update(&trip)
            .execute(trip.bob.id, trip.id, recorded.id, 1, &lunch(&trip))
            .await
            .is_ok()
    );
    // Recorded by Alice, paid by Alice and Bob.
    let paid = trip
        .record(
            &trip.alice,
            &ExpenseDetails {
                payers: Payers::new([(trip.alice_member.id, 6_000), (trip.bob_member.id, 3_000)])
                    .unwrap(),
                ..trip.dinner()
            },
        )
        .await;
    assert!(
        update(&trip)
            .execute(trip.bob.id, trip.id, paid.id, 1, &lunch(&trip))
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn refuses_outdated_versions() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let result = update(&trip)
        .execute(trip.alice.id, trip.id, dinner.id, 2, &lunch(&trip))
        .await;
    assert!(matches!(result, Err(GroupError::VersionConflict)));
}

#[tokio::test]
async fn removed_members_may_stay_but_not_join() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let lunch = trip.record(&trip.alice, &lunch(&trip)).await;
    trip.groups
        .remove_member(trip.id, trip.carol.id, 1, trip.alice.id)
        .await
        .unwrap();

    // Carol keeps her share of dinner when the title changes.
    let renamed = ExpenseDetails {
        title: ExpenseTitle::parse("Dinner in Rome").unwrap(),
        ..trip.dinner()
    };
    assert!(
        update(&trip)
            .execute(trip.alice.id, trip.id, dinner.id, 1, &renamed)
            .await
            .is_ok()
    );
    // But she cannot be added to lunch.
    let result = update(&trip)
        .execute(trip.alice.id, trip.id, lunch.id, 1, &trip.dinner())
        .await;
    assert!(matches!(result, Err(GroupError::UnknownMember)));
}

#[tokio::test]
async fn strangers_and_other_groups_find_nothing() {
    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let stranger = update(&trip)
        .execute(trip.mallory.id, trip.id, dinner.id, 1, &lunch(&trip))
        .await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));

    let other = Trip::trusting();
    let elsewhere = update(&other)
        .execute(other.alice.id, other.id, dinner.id, 1, &lunch(&other))
        .await;
    assert!(matches!(elsewhere, Err(GroupError::NotFound)));
}

#[tokio::test]
async fn an_unchanged_rate_keeps_its_source() {
    use domain::{Currency, Money, RateSnapshot, RateSource, parse_rate};

    let trip = Trip::trusting();
    let rate = |value: &str, source| RateSnapshot {
        value: parse_rate(value).unwrap(),
        source,
    };
    let dollars = ExpenseDetails {
        rate: Some(rate("0.9234", RateSource::Ecb)),
        ..trip.dinner_of(Money::new(10_000, Currency::from_code("USD").unwrap()))
    };
    let recorded = trip.record(&trip.alice, &dollars).await;

    // Clients send rates back without a source; the API calls them manual.
    let renamed = ExpenseDetails {
        title: ExpenseTitle::parse("Dinner in Rome").unwrap(),
        rate: Some(rate("0.9234", RateSource::Manual)),
        ..dollars.clone()
    };
    let changed = update(&trip)
        .execute(trip.alice.id, trip.id, recorded.id, 1, &renamed)
        .await
        .unwrap();
    assert_eq!(changed.details.rate, Some(rate("0.9234", RateSource::Ecb)));

    let corrected = ExpenseDetails {
        rate: Some(rate("0.95", RateSource::Manual)),
        ..dollars
    };
    let changed = update(&trip)
        .execute(trip.alice.id, trip.id, recorded.id, 2, &corrected)
        .await
        .unwrap();
    assert_eq!(changed.details.rate, Some(rate("0.95", RateSource::Manual)));
}

#[tokio::test]
async fn without_a_rate_the_expense_gets_the_ecb_rate() {
    use domain::{Currency, Money, RateSnapshot, RateSource, parse_rate};

    let trip = Trip::trusting();
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let francs = ExpenseDetails {
        ..trip.dinner_of(Money::new(10_000, Currency::from_code("CHF").unwrap()))
    };
    let changed = update(&trip)
        .execute(trip.alice.id, trip.id, dinner.id, 1, &francs)
        .await
        .unwrap();
    // 1 / 0.9194 € per franc.
    assert_eq!(
        changed.details.rate,
        Some(RateSnapshot {
            value: parse_rate("1.0876658690").unwrap(),
            source: RateSource::Ecb,
        })
    );
    assert_eq!(changed.amounts.base_amount.minor(), 10_877);
}

#[tokio::test]
async fn an_ecb_rate_sent_back_for_another_day_becomes_that_days_rate() {
    use std::str::FromStr;

    use chrono::NaiveDate;
    use domain::{Currency, EntryError, Money, RateSource, ReferenceRates, parse_rate};
    use rust_decimal::Decimal;

    use crate::ports::ReferenceRateRepository;

    let trip = Trip::trusting();
    let usd = Currency::from_code("USD").unwrap();
    let thursday = NaiveDate::from_ymd_opt(2026, 10, 29).unwrap();
    let rates = ReferenceRates::new(thursday, [(usd, Decimal::from_str("1.113").unwrap())]);
    trip.rates.store(&[rates.unwrap()]).await.unwrap();
    let dollars = ExpenseDetails {
        ..trip.dinner_of(Money::new(10_000, usd))
    };
    let recorded = trip.record(&trip.alice, &dollars).await;
    let fridays = recorded.details.rate.unwrap();

    // Clients send the rate back as a manual one.
    let sent_back = ExpenseDetails {
        spent_on: thursday,
        rate: Some(domain::RateSnapshot {
            source: RateSource::Manual,
            ..fridays
        }),
        ..dollars.clone()
    };
    let changed = update(&trip)
        .execute(trip.alice.id, trip.id, recorded.id, 1, &sent_back)
        .await
        .unwrap();
    let thursdays = changed.details.rate.unwrap();
    assert_eq!(thursdays.source, RateSource::Ecb);
    // 1 / 1.113
    assert_eq!(thursdays.value, parse_rate("0.8984725966").unwrap());

    // Without an ECB rate for the new day, the client has to enter one.
    let long_before = ExpenseDetails {
        spent_on: NaiveDate::from_ymd_opt(2026, 10, 20).unwrap(),
        rate: Some(domain::RateSnapshot {
            source: RateSource::Manual,
            ..thursdays
        }),
        ..dollars
    };
    let result = update(&trip)
        .execute(trip.alice.id, trip.id, recorded.id, 2, &long_before)
        .await;
    assert!(matches!(
        result,
        Err(GroupError::InvalidEntry(EntryError::RateRequired))
    ));
}
