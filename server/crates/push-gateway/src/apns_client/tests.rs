use serde_json::json;

use super::*;

fn data(pairs: &[(&str, &str)]) -> BTreeMap<String, String> {
    pairs
        .iter()
        .map(|(key, value)| ((*key).to_owned(), (*value).to_owned()))
        .collect()
}

#[test]
fn the_alert_names_a_text_of_the_app_and_threads_by_group() {
    let payload = payload(&data(&[
        ("type", "expense_created"),
        ("groupId", "g-1"),
        ("expenseId", "e-1"),
    ]));
    assert_eq!(
        payload,
        json!({
            "aps": {
                "alert": {"loc-key": "push.expense_created"},
                "mutable-content": 1,
                "sound": "default",
                "thread-id": "g-1",
            },
            "type": "expense_created",
            "groupId": "g-1",
            "expenseId": "e-1",
        })
    );
}

#[test]
fn data_without_a_type_gets_a_general_text_and_cannot_replace_aps() {
    let payload = payload(&data(&[("aps", "spoofed")]));
    assert_eq!(
        payload,
        json!({
            "aps": {
                "alert": {"loc-key": "push.update"},
                "mutable-content": 1,
                "sound": "default",
            },
        })
    );
}

#[test]
fn removed_apps_and_foreign_tokens_are_unreachable() {
    assert_eq!(
        outcome(StatusCode::GONE, "Unregistered"),
        Outcome::Unreachable
    );
    assert_eq!(
        outcome(StatusCode::BAD_REQUEST, "BadDeviceToken"),
        Outcome::Unreachable
    );
    assert_eq!(
        outcome(StatusCode::BAD_REQUEST, "DeviceTokenNotForTopic"),
        Outcome::Unreachable
    );
    for (status, reason) in [
        (StatusCode::BAD_REQUEST, "BadTopic"),
        (StatusCode::FORBIDDEN, "ExpiredProviderToken"),
        (StatusCode::TOO_MANY_REQUESTS, "TooManyRequests"),
        (StatusCode::SERVICE_UNAVAILABLE, ""),
    ] {
        assert_eq!(outcome(status, reason), Outcome::Failed, "{reason}");
    }
}
