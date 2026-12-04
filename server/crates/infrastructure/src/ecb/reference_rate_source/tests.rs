//! Reading the ECB's feed, and fetching it from a local server.

use axum::Router;
use axum::http::StatusCode;
use axum::routing::get;

use super::*;

const FEED: &str = include_str!("feed.xml");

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

fn feed_of(days: &str) -> String {
    format!(
        r#"<?xml version="1.0" encoding="UTF-8"?>
        <gesmes:Envelope xmlns:gesmes="http://www.gesmes.org/xml/2002-08-01"
                         xmlns="http://www.ecb.int/vocabulary/2002-08-01/eurofxref">
        <Cube>{days}</Cube></gesmes:Envelope>"#
    )
}

#[test]
fn reads_every_day_with_its_rates() {
    assert_eq!(
        parse(FEED).unwrap(),
        [
            rates(
                day(10, 30),
                &[
                    ("USD", "1.1172"),
                    ("JPY", "175.68"),
                    ("GBP", "0.8338"),
                    ("ISK", "136")
                ]
            ),
            rates(
                day(10, 29),
                &[
                    ("USD", "1.113"),
                    ("JPY", "175.92"),
                    ("GBP", "0.83578"),
                    ("ISK", "135.8")
                ]
            ),
        ]
    );
}

#[test]
fn leaves_out_rates_it_cannot_use() {
    // HRK was replaced by the euro and is no longer in the table.
    let feed = feed_of(
        r#"<Cube time="2026-10-30">
             <Cube currency="HRK" rate="7.5365"/>
             <Cube currency="USD" rate="1.1172"/>
             <Cube currency="GBP"/>
             <Cube currency="JPY" rate="175,68"/>
             <Cube currency="CHF" rate="0"/>
             <Cube currency="ISK" rate="1.12345678901"/>
             <Cube currency="EUR" rate="1"/>
           </Cube>
           <Cube time="2026-10-29"><Cube currency="HRK" rate="7.5"/></Cube>"#,
    );
    assert_eq!(
        parse(&feed).unwrap(),
        [
            rates(day(10, 30), &[("USD", "1.1172")]),
            rates(day(10, 29), &[]),
        ]
    );
}

#[test]
fn refuses_feeds_it_cannot_read() {
    let refused = [
        "<html><body>Maintenance</body></html>".to_owned(),
        "<Cube time='2026-10-30'><Cube currency='USD' rate='1.1'/>".to_owned() + "</Cube",
        feed_of(r#"<Cube time="30.10.2026"><Cube currency="USD" rate="1.1"/></Cube>"#),
        feed_of(r#"<Cube currency="USD" rate="1.1"/>"#),
        feed_of(r#"<Cube time="2026-10-30"><Cube currency="USD" rate="1,1"/></Cube>"#),
        feed_of(r#"<Cube time="2026-10-30"></Cube>"#),
    ];
    for feed in refused {
        assert!(parse(&feed).is_err(), "{feed}");
    }
}

/// Serves the latest day with `status` and `body`, and the last 90 days
/// from `feed.xml`.
async fn serve(status: StatusCode, body: String) -> EcbReferenceRateSource {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let base_url = format!("http://{}/stats/", listener.local_addr().unwrap());
    let app = Router::new()
        .route(
            "/stats/eurofxref-daily.xml",
            get(move || async move { (status, body) }),
        )
        .route("/stats/eurofxref-hist-90d.xml", get(|| async { FEED }));
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    EcbReferenceRateSource::with_base_url(base_url).unwrap()
}

#[tokio::test]
async fn fetches_the_feed_of_the_range() {
    let latest = feed_of(r#"<Cube time="2026-10-30"><Cube currency="USD" rate="1.1172"/></Cube>"#);
    let source = serve(StatusCode::OK, latest).await;
    let fetched = source.fetch(FetchRange::LatestDay).await.unwrap();
    assert_eq!(fetched, [rates(day(10, 30), &[("USD", "1.1172")])]);
    let fetched = source.fetch(FetchRange::Last90Days).await.unwrap();
    assert_eq!(fetched.len(), 2);
}

#[tokio::test]
async fn fails_on_errors_and_feeds_far_too_large() {
    let missing = serve(StatusCode::NOT_FOUND, String::new()).await;
    assert!(missing.fetch(FetchRange::LatestDay).await.is_err());

    let padded = FEED.replace("<Cube>", &format!("<Cube>{}", " ".repeat(MAX_FEED_BYTES)));
    let huge = serve(StatusCode::OK, padded).await;
    let error = huge.fetch(FetchRange::LatestDay).await.unwrap_err();
    assert!(
        matches!(
            std::error::Error::source(&error).and_then(|e| e.downcast_ref::<FeedError>()),
            Some(FeedError::TooLarge)
        ),
        "{error:?}"
    );
}
