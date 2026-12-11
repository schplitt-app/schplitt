use super::*;

#[test]
fn paypal_me_takes_a_name_or_the_users_own_link() {
    for input in [
        "AliceA1",
        " AliceA1 ",
        "paypal.me/AliceA1",
        "https://paypal.me/AliceA1",
        "http://www.paypal.me/AliceA1/",
        "https://www.PayPal.Me/AliceA1/12.50EUR",
        "https://paypal.me/AliceA1?country.x=DE&locale.x=de_DE",
        "paypal.me/AliceA1#top",
    ] {
        let name = PayPalMe::parse(input).unwrap();
        assert_eq!(name.as_str(), "AliceA1", "{input}");
        assert_eq!(name.link(), "https://paypal.me/AliceA1");
    }
}

#[test]
fn paypal_me_refuses_other_addresses_and_names() {
    for input in [
        "",
        "paypal.me/",
        "https://evil.example/paypal.me/AliceA1",
        "https://paypal.me.evil.example/AliceA1",
        "https://www.paypal.com/paypalme/AliceA1",
        "Alice A",
        "Alice_A",
        "abcdefghijklmnopqrstu",
        "Ålice",
    ] {
        assert_eq!(
            PayPalMe::parse(input),
            Err(PayeeError::InvalidPayPalMe),
            "{input}"
        );
    }
}

#[test]
fn iban_is_normalised_and_checked() {
    let iban = Iban::parse("de89 3704 0044 0532 0130 00").unwrap();
    assert_eq!(iban.as_str(), "DE89370400440532013000");
    assert_eq!(iban.to_string(), "DE89 3704 0044 0532 0130 00");
    assert!(Iban::parse("GB82 WEST 1234 5698 7654 32").is_ok());
    assert!(Iban::parse("NO9386011117947").is_ok());

    for input in [
        "",
        "DE",
        // Wrong check digits, wrong length, unknown country.
        "DE88370400440532013000",
        "DE8937040044053201300",
        "XX89370400440532013000",
        "DE89-3704-0044-0532-0130-00",
        "ÄE89370400440532013000",
    ] {
        assert_eq!(Iban::parse(input), Err(PayeeError::InvalidIban), "{input}");
    }
}

#[test]
fn wero_takes_international_numbers_and_addresses() {
    for (input, stored) in [
        ("+49 170 1234567", "+491701234567"),
        ("0049 (170) 123-45.67", "+491701234567"),
        ("+49 (0)170 1234567", "+491701234567"),
        ("alice@example.org", "alice@example.org"),
    ] {
        assert_eq!(WeroContact::parse(input).unwrap().as_str(), stored);
    }
    for input in [
        "0170 1234567",
        "+49 170 abc",
        "+0170 1234567",
        "+123456",
        "alice@",
        "@example.org",
        "alice@example",
        "a b@example.org",
        "alice@@example.org",
    ] {
        assert_eq!(
            WeroContact::parse(input),
            Err(PayeeError::InvalidWero),
            "{input}"
        );
    }
}

#[test]
fn an_account_holder_needs_an_iban() {
    let holder = PayeeDetails::parse_account_holder(" Alice Example ").unwrap();
    assert_eq!(holder.as_str(), "Alice Example");
    assert_eq!(
        PayeeDetails::new(None, None, Some(holder.clone()), None),
        Err(PayeeError::HolderWithoutIban)
    );
    let details = PayeeDetails::new(
        None,
        Some(Iban::parse("DE89370400440532013000").unwrap()),
        Some(holder),
        None,
    )
    .unwrap();
    assert!(!details.is_empty());
    assert!(PayeeDetails::default().is_empty());
    assert!(PayeeDetails::parse_account_holder(&"x".repeat(71)).is_err());
    assert!(PayeeDetails::parse_account_holder("  ").is_err());
}
