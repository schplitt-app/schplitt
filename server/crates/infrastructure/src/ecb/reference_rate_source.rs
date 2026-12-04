//! `ReferenceRateSource` adapter: the ECB's feeds of reference rates, one
//! for the latest day and one for the last 90 days. They list, per day,
//! how many units of about 30 currencies one euro buys:
//!
//! ```xml
//! <Cube>
//!   <Cube time="2026-10-30">
//!     <Cube currency="USD" rate="1.1172"/>
//! ```

use std::time::Duration;

use application::ports::{FetchRange, ReferenceRateSource, SourceError};
use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{Currency, ReferenceRates, parse_rate};
use quick_xml::events::{BytesStart, Event};
use quick_xml::{Reader, XmlVersion};
use rust_decimal::Decimal;

/// Both feeds are updated on working days around 16:00 CET.
const FEEDS_URL: &str = "https://www.ecb.europa.eu/stats/eurofxref/";
const LATEST_DAY: &str = "eurofxref-daily.xml";
const LAST_90_DAYS: &str = "eurofxref-hist-90d.xml";

const HTTP_TIMEOUT: Duration = Duration::from_secs(30);

/// The 90 days have about 70 KB; anything far larger is not the feed.
const MAX_FEED_BYTES: usize = 1024 * 1024;

pub struct EcbReferenceRateSource {
    http: reqwest::Client,
    /// Where the feeds are, ending in a slash.
    base_url: String,
}

#[derive(Debug, thiserror::Error)]
enum FeedError {
    #[error(transparent)]
    Http(#[from] reqwest::Error),
    #[error("the feed is larger than {MAX_FEED_BYTES} bytes")]
    TooLarge,
    #[error("the feed is not UTF-8")]
    NotUtf8,
    #[error("the feed is not valid XML: {0}")]
    Xml(String),
    #[error("the feed has an unexpected form: {0}")]
    Unexpected(String),
}

impl EcbReferenceRateSource {
    /// # Errors
    ///
    /// If the HTTP client cannot be built.
    pub fn new() -> Result<Self, reqwest::Error> {
        Self::with_base_url(FEEDS_URL.to_owned())
    }

    fn with_base_url(base_url: String) -> Result<Self, reqwest::Error> {
        let http = crate::http_client::builder(HTTP_TIMEOUT).build()?;
        Ok(Self { http, base_url })
    }

    async fn download(&self, range: FetchRange) -> Result<String, FeedError> {
        let feed = match range {
            FetchRange::LatestDay => LATEST_DAY,
            FetchRange::Last90Days => LAST_90_DAYS,
        };
        let url = format!("{}{feed}", self.base_url);
        let mut response = self.http.get(url).send().await?.error_for_status()?;
        let mut body = Vec::new();
        while let Some(chunk) = response.chunk().await? {
            if body.len() + chunk.len() > MAX_FEED_BYTES {
                return Err(FeedError::TooLarge);
            }
            body.extend_from_slice(&chunk);
        }
        String::from_utf8(body).map_err(|_| FeedError::NotUtf8)
    }
}

#[async_trait]
impl ReferenceRateSource for EcbReferenceRateSource {
    async fn fetch(&self, range: FetchRange) -> Result<Vec<ReferenceRates>, SourceError> {
        let feed = self
            .download(range)
            .await
            .map_err(|error| SourceError(Box::new(error)))?;
        parse(&feed).map_err(|error| SourceError(Box::new(error)))
    }
}

/// Reads the days and their rates. A rate that cannot be used, such as a
/// malformed one or one for a currency not in the currency table, is left
/// out, so the others still count.
fn parse(feed: &str) -> Result<Vec<ReferenceRates>, FeedError> {
    let mut reader = Reader::from_str(feed);
    let mut days = Vec::new();
    let mut current: Option<(NaiveDate, Vec<(Currency, Decimal)>)> = None;
    loop {
        let element = match reader.read_event() {
            Ok(Event::Start(element) | Event::Empty(element)) => element,
            Ok(Event::Eof) => break,
            Ok(_) => continue,
            Err(error) => return Err(FeedError::Xml(error.to_string())),
        };
        if element.local_name().as_ref() != "Cube" {
            continue;
        }
        if let Some(time) = attribute(&element, "time")? {
            let day = NaiveDate::parse_from_str(&time, "%Y-%m-%d")
                .map_err(|_| FeedError::Unexpected(format!("the day {time:?}")))?;
            days.extend(current.replace((day, Vec::new())).map(rates).transpose()?);
        } else if let Some(code) = attribute(&element, "currency")? {
            let (day, per_euro) = current
                .as_mut()
                .ok_or_else(|| FeedError::Unexpected("a rate outside a day".to_owned()))?;
            let rate = attribute(&element, "rate")?;
            if let Some(rate) = usable(&code, rate.as_deref()) {
                per_euro.push(rate);
            } else {
                tracing::warn!(%day, code, rate, "leaving out an ECB rate");
            }
        }
    }
    days.extend(current.map(rates).transpose()?);
    if days.iter().all(|day| day.per_euro().next().is_none()) {
        return Err(FeedError::Unexpected("no rates".to_owned()));
    }
    Ok(days)
}

/// A rate per euro the domain accepts, for a currency in the table.
fn usable(code: &str, rate: Option<&str>) -> Option<(Currency, Decimal)> {
    let currency = Currency::from_code(code).ok()?;
    let rate = parse_rate(rate?).ok()?;
    ReferenceRates::new(NaiveDate::MIN, [(currency, rate)]).ok()?;
    Some((currency, rate))
}

/// Only rates [`usable`] let through reach this; an error would mean the
/// two disagree.
fn rates(
    (day, per_euro): (NaiveDate, Vec<(Currency, Decimal)>),
) -> Result<ReferenceRates, FeedError> {
    ReferenceRates::new(day, per_euro)
        .map_err(|error| FeedError::Unexpected(format!("{day}: {error}")))
}

fn attribute(element: &BytesStart<'_>, name: &str) -> Result<Option<String>, FeedError> {
    let xml = |error: &dyn std::fmt::Display| FeedError::Xml(error.to_string());
    element
        .try_get_attribute(name)
        .map_err(|error| xml(&error))?
        .map(|attribute| {
            attribute
                .normalized_value(XmlVersion::Implicit1_0)
                .map(|value| value.trim().to_owned())
                .map_err(|error| xml(&error))
        })
        .transpose()
}

#[cfg(test)]
mod tests;
