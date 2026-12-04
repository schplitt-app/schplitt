//! Unit tests for our cookies' attributes.

use axum::http::HeaderValue;

use super::*;

#[test]
fn reads_its_own_value_among_others() {
    let mut headers = HeaderMap::new();
    headers.append(COOKIE, HeaderValue::from_static("theme=dark; sid=one"));
    headers.append(COOKIE, HeaderValue::from_static("other=x;sid=two; empty="));
    let read = |name: &str| WebCookie::new(name.to_owned(), false).read(&headers);
    assert_eq!(read("sid").as_deref(), Some("one"));
    assert_eq!(read("missing"), None);
    assert_eq!(read("empty"), None);
}

#[test]
fn decodes_what_the_jar_encoded() {
    let mut headers = HeaderMap::new();
    headers.append(
        COOKIE,
        HeaderValue::from_static("sid=%2Fgroups%2F7%3Fx%3D1"),
    );
    assert_eq!(
        WebCookie::new("sid".to_owned(), false)
            .read(&headers)
            .as_deref(),
        Some("/groups/7?x=1")
    );
}

#[test]
fn ignores_cookies_whose_name_only_decodes_to_ours() {
    // Browsers do not apply the `__Host-` rules to the encoded name, so a
    // sibling subdomain can set it.
    let mut headers = HeaderMap::new();
    headers.append(
        COOKIE,
        HeaderValue::from_static("%5F%5FHost-sid=planted; __Host-sid=own"),
    );
    let cookie = WebCookie::new("__Host-sid".to_owned(), true);
    assert_eq!(cookie.read(&headers).as_deref(), Some("own"));

    let mut planted_only = HeaderMap::new();
    planted_only.append(COOKIE, HeaderValue::from_static("%5F%5FHost-sid=planted"));
    assert_eq!(cookie.read(&planted_only), None);
}

#[test]
fn sets_and_removes_with_the_security_attributes() {
    let cookie = WebCookie::new("__Host-sid".to_owned(), true);
    assert_eq!(
        cookie
            .with_value("abc", Duration::from_secs(60))
            .to_string(),
        "__Host-sid=abc; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=60"
    );
    assert_eq!(
        cookie.removal().to_string(),
        "__Host-sid=; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=0"
    );
    let plain = WebCookie::new("sid".to_owned(), false);
    assert!(!plain.removal().to_string().contains("Secure"));
}

#[test]
fn encodes_values_that_would_add_attributes() {
    let cookie = WebCookie::new("sid".to_owned(), false).with_value("a;b c", Duration::ZERO);
    assert!(
        cookie.encoded().to_string().starts_with("sid=a%3Bb%20c;"),
        "{}",
        cookie.encoded()
    );
}
