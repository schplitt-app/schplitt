//! Unit tests for the sign-in helpers: return paths and the attempt cookie.

use super::*;

#[test]
fn keeps_only_paths_of_the_web_app() {
    for local in ["/", "/groups/7?tab=balances", "/a.b/c-d_e~f"] {
        assert!(is_local_path(local), "{local}");
    }
    for foreign in [
        "",
        "groups",
        "//evil.example",
        "/\\evil.example",
        "https://evil.example",
        "/a b",
        "/a;b",
        "/a\nb",
    ] {
        assert!(!is_local_path(foreign), "{foreign:?}");
    }
    assert!(!is_local_path(&format!(
        "/{}",
        "a".repeat(MAX_RETURN_PATH_LEN)
    )));
}

#[test]
fn round_trips_the_attempt_through_the_cookie_value() {
    let pending = PendingLogin {
        state: "s-1_A".to_owned(),
        nonce: "n".to_owned(),
        code_verifier: "v".to_owned(),
    };
    let value = encode(&pending, "/groups/7.json?x=1");
    assert_eq!(value, "n.v./groups/7.json?x=1");
    assert_eq!(
        decode("s-1_A", &value),
        Some((pending, "/groups/7.json?x=1"))
    );
    assert_eq!(decode("s", "n.v"), None);
    assert_eq!(decode("s", ".v./"), None);
    assert_eq!(decode("s", "n.v.//evil.example"), None);
}
