//! Unit tests for `PUBLIC_URL`, the origin check and the cookie names.

use axum::http::HeaderValue;

use super::*;

#[test]
fn accepts_only_plain_http_urls() {
    let config = WebConfig::new("https://Schplitt.Example:443/").unwrap();
    assert_eq!(config.url("/"), "https://schplitt.example/");
    assert_eq!(
        WebConfig::new("http://localhost:5173").unwrap().url("/x"),
        "http://localhost:5173/x"
    );
    for invalid in [
        "schplitt.example",
        "ftp://schplitt.example",
        "https://schplitt.example/app",
        "https://schplitt.example/?a=b",
        "https://user@schplitt.example",
    ] {
        assert!(WebConfig::new(invalid).is_err(), "{invalid}");
    }
}

#[test]
fn tells_plain_http_to_other_machines_apart() {
    for local in [
        "http://localhost:8080",
        "http://schplitt.localhost",
        "http://127.0.0.1:8080",
        "http://[::1]:8080",
        "https://schplitt.example",
        "https://192.168.178.15",
    ] {
        assert!(
            !WebConfig::new(local).unwrap().is_plain_http_remotely(),
            "{local}"
        );
    }
    for remote in [
        "http://schplitt.example",
        "http://192.168.178.15:8080",
        "http://localhost.example",
    ] {
        assert!(
            WebConfig::new(remote).unwrap().is_plain_http_remotely(),
            "{remote}"
        );
    }
}

#[test]
fn checks_the_origin_or_fetch_metadata() {
    let config = WebConfig::new("https://schplitt.example").unwrap();
    let headers = |pairs: &[(&'static str, &'static str)]| {
        let mut headers = HeaderMap::new();
        for (name, value) in pairs {
            headers.insert(*name, HeaderValue::from_static(value));
        }
        headers
    };
    assert!(config.is_same_origin(&headers(&[("origin", "https://schplitt.example")])));
    assert!(!config.is_same_origin(&headers(&[("origin", "https://evil.schplitt.example")])));
    assert!(!config.is_same_origin(&headers(&[("origin", "null")])));
    assert!(!config.is_same_origin(&headers(&[
        ("origin", "https://evil.example"),
        ("sec-fetch-site", "same-origin"),
    ])));
    assert!(config.is_same_origin(&headers(&[("sec-fetch-site", "same-origin")])));
    assert!(!config.is_same_origin(&headers(&[("sec-fetch-site", "same-site")])));
    assert!(!config.is_same_origin(&headers(&[])));
}

#[test]
fn uses_host_only_secure_cookies_over_https() {
    let https = WebConfig::new("https://schplitt.example").unwrap();
    assert_eq!(
        https.session_cookie(),
        WebCookie::new("__Host-schplitt_session".to_owned(), true)
    );
    assert_eq!(
        https.login_cookie("s-1_A"),
        Some(WebCookie::new(
            "__Host-schplitt_login_s-1_A".to_owned(),
            true
        ))
    );
    let http = WebConfig::new("http://localhost:5173").unwrap();
    assert_eq!(
        http.session_cookie(),
        WebCookie::new("schplitt_session".to_owned(), false)
    );
}

#[test]
fn names_login_cookies_only_after_states_we_create() {
    let config = WebConfig::new("https://schplitt.example").unwrap();
    let too_long = "a".repeat(MAX_STATE_LEN + 1);
    for state in ["", "a=b", "a;b", "a b", too_long.as_str()] {
        assert_eq!(config.login_cookie(state), None, "{state:?}");
    }
}
