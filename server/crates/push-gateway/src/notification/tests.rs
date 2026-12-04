use serde_json::json;

use super::*;

fn request(notifications: &serde_json::Value) -> NotificationRequest {
    serde_json::from_value(json!({ "notifications": notifications })).unwrap()
}

fn fcm(token: &str) -> serde_json::Value {
    json!({"transport": "fcm", "token": token, "data": {"type": "expense_created"}})
}

#[test]
fn reads_the_protocol_of_adr_0022() {
    let request = request(&json!([
        fcm("fcm:token"),
        {"transport": "apns", "token": "abcdef", "data": {}},
        {"transport": "apns_sandbox", "token": "ABCDEF", "data": {"groupId": "g"}},
    ]));
    assert_eq!(request.validate(), Ok(()));
    assert_eq!(request.notifications[1].transport, Transport::Apns);
    assert_eq!(request.notifications[2].transport, Transport::ApnsSandbox);
    assert_eq!(request.notifications[0].data["type"], "expense_created");
}

#[test]
fn unknown_transports_fields_and_non_string_data_are_refused() {
    let parse = |notification: serde_json::Value| {
        serde_json::from_value::<NotificationRequest>(json!({ "notifications": [notification] }))
    };
    assert!(parse(json!({"transport": "unifiedpush", "token": "t", "data": {}})).is_err());
    assert!(parse(json!({"transport": "fcm", "token": "t", "data": {}, "extra": 1})).is_err());
    assert!(parse(json!({"transport": "fcm", "token": "t", "data": {"n": 1}})).is_err());
}

#[test]
fn a_request_carries_one_to_a_hundred_notifications() {
    assert_eq!(request(&json!([])).validate(), Err(InvalidRequest::Count));
    let hundred: Vec<_> = (0..MAX_NOTIFICATIONS).map(|_| fcm("t")).collect();
    assert_eq!(request(&json!(hundred)).validate(), Ok(()));
    let more: Vec<_> = (0..=MAX_NOTIFICATIONS).map(|_| fcm("t")).collect();
    assert_eq!(request(&json!(more)).validate(), Err(InvalidRequest::Count));
}

#[test]
fn tokens_must_fit_their_transport() {
    let long = "a".repeat(MAX_TOKEN_CHARS + 1);
    for (notification, valid) in [
        (fcm("fcm:token-1"), true),
        (fcm(""), false),
        (fcm("with space"), false),
        (fcm(&long), false),
        (
            json!({"transport": "apns", "token": "0a1B", "data": {}}),
            true,
        ),
        (
            json!({"transport": "apns", "token": "xyz", "data": {}}),
            false,
        ),
    ] {
        let result = request(&json!([fcm("ok"), notification.clone()])).validate();
        let expected = if valid {
            Ok(())
        } else {
            Err(InvalidRequest::Token(1))
        };
        assert_eq!(result, expected, "{notification}");
    }
}

#[test]
fn data_is_limited() {
    let big = "x".repeat(MAX_DATA_BYTES);
    let request = request(&json!([{"transport": "fcm", "token": "t", "data": {"k": big}}]));
    assert_eq!(request.validate(), Err(InvalidRequest::Data(0)));
}

#[test]
fn outcomes_are_written_as_statuses() {
    let response = NotificationResponse {
        results: vec![
            Outcome::Sent,
            Outcome::Unreachable,
            Outcome::Failed,
            Outcome::RateLimited,
        ],
    };
    assert_eq!(
        serde_json::to_value(response).unwrap(),
        json!({"results": [
            {"status": "sent"},
            {"status": "unreachable"},
            {"status": "failed"},
            {"status": "rate_limited"},
        ]})
    );
}
