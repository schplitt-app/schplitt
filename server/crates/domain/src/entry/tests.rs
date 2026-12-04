//! Unit tests for what expenses and payments share.

use std::str::FromStr;

use super::*;

fn currency(code: &str) -> Currency {
    Currency::from_code(code).unwrap()
}

fn snapshot(value: &str, source: RateSource) -> RateSnapshot {
    RateSnapshot {
        value: Decimal::from_str(value).unwrap(),
        source,
    }
}

#[test]
fn notes_span_lines_and_may_be_empty() {
    let note = Note::parse("  Pizza\r\n\tand wine \n").unwrap().unwrap();
    assert_eq!(note.as_str(), "Pizza\n\tand wine");
    assert_eq!(Note::parse(" \n "), Ok(None));
    assert_eq!(
        Note::parse("a\u{200B}b"),
        Err(NameError::InvisibleCharacters)
    );
    assert_eq!(
        Note::parse("a\u{0007}b"),
        Err(NameError::InvisibleCharacters)
    );
    let longest = "é".repeat(MAX_NOTE_CHARS);
    assert!(Note::parse(&longest).unwrap().is_some());
    assert_eq!(
        Note::parse(&format!("{longest}é")),
        Err(NameError::TooLong {
            max: MAX_NOTE_CHARS
        })
    );
    // Composed to NFC: "e" with a combining accent becomes "é".
    assert_eq!(
        Note::parse("Cafe\u{301}").unwrap().unwrap().as_str(),
        "Café"
    );
}

fn day(day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 10, day).unwrap()
}

#[test]
fn an_unchanged_rate_keeps_its_source() {
    let usd = currency("USD");
    let ecb = snapshot("0.9234", RateSource::Ecb);
    let sent_back = snapshot("0.9234", RateSource::Manual);
    let before = Some((ecb, usd, day(30)));
    assert_eq!(sent_back.keeping_source(usd, day(30), before), Some(ecb));
    // A new value, or the same value for another currency, was entered.
    let corrected = snapshot("0.95", RateSource::Manual);
    assert_eq!(
        corrected.keeping_source(usd, day(30), before),
        Some(corrected)
    );
    assert_eq!(
        sent_back.keeping_source(currency("GBP"), day(30), before),
        Some(sent_back)
    );
    assert_eq!(
        sent_back.keeping_source(usd, day(30), None),
        Some(sent_back)
    );
}

#[test]
fn an_unchanged_ecb_rate_for_another_day_is_dropped() {
    let usd = currency("USD");
    let sent_back = snapshot("0.9234", RateSource::Manual);
    let ecb = snapshot("0.9234", RateSource::Ecb);
    assert_eq!(
        sent_back.keeping_source(usd, day(29), Some((ecb, usd, day(30)))),
        None
    );
    // A rate entered by hand stays one, whatever the day.
    assert_eq!(
        sent_back.keeping_source(usd, day(29), Some((sent_back, usd, day(30)))),
        Some(sent_back)
    );
}

#[test]
fn conversions_need_a_rate_for_foreign_currencies_only() {
    let eur = currency("EUR");
    let manual = Some(snapshot("0.9", RateSource::Manual));
    assert_eq!(conversion(Money::new(100, eur), None, eur), Ok(None));
    assert_eq!(
        conversion(Money::new(100, eur), manual, eur),
        Err(EntryError::RateNotAllowed)
    );
    let dollars = Money::new(100, currency("USD"));
    assert_eq!(
        conversion(dollars, None, eur),
        Err(EntryError::RateRequired)
    );
    assert!(conversion(dollars, manual, eur).unwrap().is_some());
    for minor in [0, -1, MAX_AMOUNT + 1] {
        assert_eq!(
            conversion(Money::new(minor, eur), None, eur),
            Err(EntryError::InvalidAmount)
        );
    }
}
