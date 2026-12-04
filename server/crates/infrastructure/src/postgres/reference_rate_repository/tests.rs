//! The ECB's reference rates against `PostgreSQL`.

use super::*;
use crate::postgres::MIGRATOR;

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

fn day(month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, month, day).unwrap()
}

fn rates(on: NaiveDate, per_euro: &[(&str, &str)]) -> ReferenceRates {
    ReferenceRates::new(
        on,
        per_euro
            .iter()
            .map(|&(code, rate)| (currency(code), parse_rate(rate).unwrap())),
    )
    .unwrap()
}

/// Thursday has USD and GBP, Friday only USD.
async fn stored(pool: &PgPool) -> PgReferenceRateRepository {
    let repository = PgReferenceRateRepository::new(pool.clone());
    let changed = repository
        .store(&[
            rates(day(10, 29), &[("USD", "1.113"), ("GBP", "0.83578")]),
            rates(day(10, 30), &[("USD", "1.1172")]),
        ])
        .await
        .unwrap();
    assert_eq!(changed, 3);
    repository
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn finds_the_latest_day_in_the_range_with_all_currencies(pool: PgPool) {
    let repository = stored(&pool).await;
    let usd = [currency("USD")];
    let both = [currency("USD"), currency("GBP")];

    let found = repository
        .find(day(10, 26)..=day(11, 1), &usd)
        .await
        .unwrap();
    assert_eq!(found, Some(rates(day(10, 30), &[("USD", "1.1172")])));

    let found = repository
        .find(day(10, 26)..=day(11, 1), &both)
        .await
        .unwrap();
    assert_eq!(
        found,
        Some(rates(day(10, 29), &[("USD", "1.113"), ("GBP", "0.83578")]))
    );

    let found = repository
        .find(day(10, 26)..=day(10, 29), &usd)
        .await
        .unwrap();
    assert_eq!(found, Some(rates(day(10, 29), &[("USD", "1.113")])));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn finds_nothing_outside_the_range_or_for_other_currencies(pool: PgPool) {
    let repository = stored(&pool).await;
    let none = [
        repository
            .find(day(10, 31)..=day(11, 6), &[currency("USD")])
            .await,
        repository
            .find(day(10, 22)..=day(10, 28), &[currency("USD")])
            .await,
        repository
            .find(day(10, 26)..=day(11, 1), &[currency("CHF")])
            .await,
        repository
            .find(
                day(10, 26)..=day(11, 1),
                &[currency("USD"), currency("CHF")],
            )
            .await,
        repository.find(day(10, 26)..=day(11, 1), &[]).await,
        repository
            .find(
                day(10, 26)..=day(11, 1),
                &[currency("USD"), currency("USD")],
            )
            .await,
    ];
    for found in none {
        assert_eq!(found.unwrap(), None);
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn storing_again_counts_only_new_and_changed_rates(pool: PgPool) {
    let repository = stored(&pool).await;
    let changed = repository
        .store(&[
            rates(day(10, 29), &[("USD", "1.1130"), ("GBP", "0.836")]),
            rates(day(10, 30), &[("USD", "1.1172"), ("GBP", "0.8338")]),
        ])
        .await
        .unwrap();
    // GBP changed on Thursday and is new on Friday; USD stayed.
    assert_eq!(changed, 2);
    let found = repository
        .find(day(10, 29)..=day(10, 29), &[currency("GBP")])
        .await
        .unwrap();
    assert_eq!(found, Some(rates(day(10, 29), &[("GBP", "0.836")])));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_day_given_twice_keeps_its_last_rates(pool: PgPool) {
    let repository = PgReferenceRateRepository::new(pool.clone());
    let changed = repository
        .store(&[
            rates(day(10, 30), &[("USD", "1.1")]),
            rates(day(10, 30), &[("USD", "1.1172")]),
        ])
        .await
        .unwrap();
    assert_eq!(changed, 1);
    let found = repository
        .find(day(10, 30)..=day(10, 30), &[currency("USD")])
        .await
        .unwrap();
    assert_eq!(found, Some(rates(day(10, 30), &[("USD", "1.1172")])));
    assert_eq!(repository.store(&[]).await.unwrap(), 0);
}
