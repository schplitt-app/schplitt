//! Unit tests for refreshing the ECB's rates.

use std::str::FromStr;
use std::sync::Mutex;
use std::sync::atomic::Ordering;

use async_trait::async_trait;
use domain::{Currency, ReferenceRates};
use rust_decimal::Decimal;

use super::*;
use crate::testing::{InMemoryReferenceRates, friday, friday_rates};

/// Hands out what it was given, or fails if it was given nothing, and
/// remembers the ranges asked for.
struct Feed(Mutex<Option<Vec<ReferenceRates>>>, Mutex<Vec<FetchRange>>);

#[async_trait]
impl ReferenceRateSource for Feed {
    async fn fetch(&self, range: FetchRange) -> Result<Vec<ReferenceRates>, SourceError> {
        self.1.lock().unwrap().push(range);
        self.0
            .lock()
            .unwrap()
            .clone()
            .ok_or_else(|| SourceError("unreachable".into()))
    }
}

fn thursday() -> ReferenceRates {
    let thursday = NaiveDate::from_ymd_opt(2026, 10, 29).unwrap();
    let usd = (
        Currency::from_code("USD").unwrap(),
        Decimal::from_str("1.113").unwrap(),
    );
    ReferenceRates::new(thursday, [usd]).unwrap()
}

fn refresh(
    feed: Option<Vec<ReferenceRates>>,
    rates: &Arc<InMemoryReferenceRates>,
) -> RefreshReferenceRates {
    RefreshReferenceRates::new(
        Arc::new(Feed(Mutex::new(feed), Mutex::default())),
        rates.clone(),
    )
}

#[tokio::test]
async fn stores_the_fetched_rates_and_counts_the_new_ones() {
    let rates = Arc::new(InMemoryReferenceRates::empty());
    let refreshed = refresh(Some(vec![friday_rates(), thursday()]), &rates)
        .execute(FetchRange::Last90Days)
        .await
        .unwrap();
    assert_eq!(
        refreshed,
        Refreshed {
            changed: 5,
            latest: Some(friday()),
        }
    );
    assert_eq!(rates.days(), [thursday(), friday_rates()]);
}

#[tokio::test]
async fn fetching_the_same_rates_again_changes_nothing() {
    let rates = Arc::new(InMemoryReferenceRates::default());
    let refreshed = refresh(Some(vec![friday_rates()]), &rates)
        .execute(FetchRange::Last90Days)
        .await
        .unwrap();
    assert_eq!(refreshed.changed, 0);
    assert_eq!(rates.days(), [friday_rates()]);
}

#[tokio::test]
async fn an_empty_feed_finds_no_latest_day() {
    let rates = Arc::new(InMemoryReferenceRates::empty());
    let refreshed = refresh(Some(Vec::new()), &rates)
        .execute(FetchRange::Last90Days)
        .await
        .unwrap();
    assert_eq!(
        refreshed,
        Refreshed {
            changed: 0,
            latest: None,
        }
    );
}

#[tokio::test]
async fn reports_why_it_failed() {
    let rates = Arc::new(InMemoryReferenceRates::empty());
    let unreachable = refresh(None, &rates).execute(FetchRange::Last90Days).await;
    assert!(matches!(unreachable, Err(RefreshError::Source(_))));

    rates.broken.store(true, Ordering::SeqCst);
    let broken = refresh(Some(vec![friday_rates()]), &rates)
        .execute(FetchRange::Last90Days)
        .await;
    assert!(matches!(broken, Err(RefreshError::Storage(_))));
}

#[tokio::test]
async fn fetches_the_range_asked_for() {
    let rates = Arc::new(InMemoryReferenceRates::empty());
    let feed = Arc::new(Feed(Mutex::new(Some(Vec::new())), Mutex::default()));
    let refresh = RefreshReferenceRates::new(feed.clone(), rates);
    refresh.execute(FetchRange::LatestDay).await.unwrap();
    refresh.execute(FetchRange::Last90Days).await.unwrap();
    assert_eq!(
        *feed.1.lock().unwrap(),
        [FetchRange::LatestDay, FetchRange::Last90Days]
    );
}
