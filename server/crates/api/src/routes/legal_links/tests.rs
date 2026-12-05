use super::*;

#[test]
fn missing_or_empty_values_name_no_page() {
    assert_eq!(LegalLinks::new(None, Some("  ")), Ok(LegalLinks::default()));
}

#[test]
fn keeps_absolute_http_urls() {
    let links = LegalLinks::new(
        Some("https://schplitt.example.org/datenschutz"),
        Some(" http://schplitt.example.org/impressum "),
    )
    .unwrap();

    assert_eq!(
        links.privacy_policy.as_deref(),
        Some("https://schplitt.example.org/datenschutz")
    );
    assert_eq!(
        links.legal_notice.as_deref(),
        Some("http://schplitt.example.org/impressum")
    );
}

#[test]
fn refuses_relative_paths_and_other_schemes() {
    for value in [
        "/datenschutz",
        "mailto:privacy@example.org",
        "javascript:alert(1)",
        "not a url",
    ] {
        assert_eq!(
            LegalLinks::new(Some(value), None),
            Err(LegalLinksError {
                variable: "PRIVACY_POLICY_URL",
                value: value.to_owned(),
            }),
            "{value}"
        );
    }
    assert!(LegalLinks::new(None, Some("ftp://example.org/x")).is_err());
}
