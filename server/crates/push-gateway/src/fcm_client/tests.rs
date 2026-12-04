use serde_json::json;

use super::*;

fn error(status: &str, code: Option<&str>) -> Vec<u8> {
    let details = code.map_or_else(Vec::new, |code| {
        vec![json!({
            "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError",
            "errorCode": code,
        })]
    });
    serde_json::to_vec(&json!({
        "error": {"code": 400, "message": "…", "status": status, "details": details}
    }))
    .unwrap()
}

#[test]
fn unregistered_and_foreign_tokens_are_unreachable() {
    assert_eq!(
        outcome(&error("NOT_FOUND", Some("UNREGISTERED"))),
        Outcome::Unreachable
    );
    assert_eq!(
        outcome(&error("PERMISSION_DENIED", Some("SENDER_ID_MISMATCH"))),
        Outcome::Unreachable
    );
}

#[test]
fn other_errors_delete_nothing() {
    // A 404 without UNREGISTERED is a wrong project or URL: deleting
    // devices then would delete them all.
    for body in [
        error("INVALID_ARGUMENT", Some("INVALID_ARGUMENT")),
        error("RESOURCE_EXHAUSTED", Some("QUOTA_EXCEEDED")),
        error("UNAVAILABLE", Some("UNAVAILABLE")),
        error("UNAUTHENTICATED", None),
        error("NOT_FOUND", None),
        b"<html>no such project</html>".to_vec(),
    ] {
        assert_eq!(outcome(&body), Outcome::Failed);
    }
}

#[test]
fn a_file_that_is_no_service_account_is_refused() {
    crate::install_crypto_provider();
    let http = reqwest::Client::new();
    assert!(matches!(
        FcmClient::new("{}", http.clone()),
        Err(FcmConfigError::File(_))
    ));
    let account = json!({
        "project_id": "p", "private_key": "nope", "client_email": "e", "token_uri": "t"
    });
    assert!(matches!(
        FcmClient::new(&account.to_string(), http),
        Err(FcmConfigError::Key(_))
    ));
}
