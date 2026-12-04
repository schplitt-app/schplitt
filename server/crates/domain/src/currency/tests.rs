//! Unit tests for the ISO 4217 currency table.

use super::*;

#[test]
fn looks_up_minor_units() {
    assert_eq!(Currency::from_code("EUR").unwrap().minor_units(), 2);
    assert_eq!(Currency::from_code("JPY").unwrap().minor_units(), 0);
    assert_eq!(Currency::from_code("KWD").unwrap().minor_units(), 3);
}

#[test]
fn rejects_unknown_and_lower_case_codes() {
    assert_eq!(
        Currency::from_code("XYZ"),
        Err(UnknownCurrency("XYZ".to_owned()))
    );
    assert!(Currency::from_code("eur").is_err());
    assert!(Currency::from_code("").is_err());
}

#[test]
fn parses_and_displays_the_code() {
    let chf: Currency = "CHF".parse().unwrap();
    assert_eq!(chf.to_string(), "CHF");
}

#[test]
fn table_is_sorted_unique_and_well_formed() {
    assert!(CURRENCIES.windows(2).all(|pair| pair[0].0 < pair[1].0));
    for (code, minor_units) in CURRENCIES {
        assert!(code.len() == 3 && code.bytes().all(|b| b.is_ascii_uppercase()));
        assert!(*minor_units <= 3, "{code} has {minor_units} minor units");
    }
    assert_eq!(Currency::all().count(), CURRENCIES.len());
}
