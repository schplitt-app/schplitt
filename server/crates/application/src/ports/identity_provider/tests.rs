//! Unit tests for reading `OIDC_ADD_PASSKEY_PARAMS`.

use super::*;

fn pairs(value: &str) -> Vec<(String, String)> {
    AuthorizationParameters::parse(value)
        .unwrap()
        .pairs()
        .to_vec()
}

#[test]
fn reads_name_value_pairs_in_order() {
    assert_eq!(
        pairs("kc_action=webauthn-register-passwordless"),
        [(
            "kc_action".to_owned(),
            "webauthn-register-passwordless".to_owned()
        )]
    );
    assert_eq!(
        pairs(" a=1&b=x:y "),
        [
            ("a".to_owned(), "1".to_owned()),
            ("b".to_owned(), "x:y".to_owned())
        ]
    );
}

#[test]
fn refuses_what_is_not_plain_pairs() {
    for value in [
        "",
        "kc_action",
        "=x",
        "a=",
        "a=1&",
        "a=1&&b=2",
        "a=b c",
        "a=%20",
        "a=1=2",
    ] {
        assert!(
            AuthorizationParameters::parse(value).is_err(),
            "{value:?} was accepted"
        );
    }
}

#[test]
fn refuses_parameters_of_oidc_itself() {
    for name in [
        "redirect_uri",
        "client_id",
        "scope",
        "state",
        "nonce",
        "resource",
        "prompt",
    ] {
        let value = format!("kc_action=x&{name}=y");
        assert!(
            AuthorizationParameters::parse(&value).is_err(),
            "{name} was accepted"
        );
    }
}
