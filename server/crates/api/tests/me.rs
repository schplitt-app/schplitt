//! `PATCH /api/v1/me`: users change their own profile (ADR 0004).

mod support;

use axum::body::Body;
use axum::http::{Request, Response, StatusCode, header};
use domain::UserId;
use serde_json::{Value, json};
use support::{Fakes, json_body};
use uuid::Uuid;

async fn patch(fakes: &Fakes, body: &Value, authorization: Option<&str>) -> Response<Body> {
    let mut request = Request::patch("/api/v1/me").header(header::CONTENT_TYPE, "application/json");
    if let Some(value) = authorization {
        request = request.header(header::AUTHORIZATION, value);
    }
    fakes
        .send(request.body(Body::from(body.to_string())).unwrap())
        .await
}

fn alice() -> UserId {
    UserId::from_uuid(Uuid::from_u128(1))
}

#[tokio::test]
async fn changes_name_and_default_currency() {
    let fakes = Fakes::new();
    let body = json!({ "displayName": "  Ali  ", "defaultCurrency": "USD" });
    let response = patch(&fakes, &body, Some("Bearer good")).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "id": "00000000-0000-0000-0000-000000000001",
            "displayName": "Ali",
            "email": "alice@example.com",
            "locale": "de",
            "defaultCurrency": "USD",
            "approved": true,
            "admin": false,
            "paymentDetails": {
                "paypalMe": null,
                "paypalMeLink": null,
                "iban": null,
                "accountHolder": null,
                "wero": null,
            },
        })
    );
    let stored = fakes.profiles.get(alice()).unwrap();
    assert_eq!(stored.display_name, "Ali");
    assert_eq!(stored.default_currency.code(), "USD");
}

#[tokio::test]
async fn keeps_what_the_request_leaves_out() {
    let fakes = Fakes::new();
    let response = patch(
        &fakes,
        &json!({ "defaultCurrency": "CHF" }),
        Some("Bearer good"),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    let body = json_body(response).await;
    assert_eq!(body["displayName"], "Alice");
    assert_eq!(body["defaultCurrency"], "CHF");
}

#[tokio::test]
async fn refuses_invalid_values() {
    for (body, code) in [
        (json!({ "displayName": "   " }), "invalid_name"),
        (json!({ "displayName": "x".repeat(101) }), "invalid_name"),
        (json!({ "displayName": "Al\u{202e}ice" }), "invalid_name"),
        (json!({ "defaultCurrency": "eur" }), "unknown_currency"),
        (json!({ "defaultCurrency": "XYZ" }), "unknown_currency"),
    ] {
        let fakes = Fakes::new();
        let response = patch(&fakes, &body, Some("Bearer good")).await;
        assert_eq!(
            response.status(),
            StatusCode::UNPROCESSABLE_ENTITY,
            "{body}"
        );
        assert_eq!(json_body(response).await["code"], code, "{body}");
        assert_eq!(fakes.profiles.get(alice()).unwrap().display_name, "Alice");
    }
}

#[tokio::test]
async fn refuses_unknown_fields() {
    let fakes = Fakes::new();
    let response = patch(&fakes, &json!({ "locale": "en" }), Some("Bearer good")).await;
    assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
}

#[tokio::test]
async fn needs_a_signed_in_user() {
    let fakes = Fakes::new();
    let response = patch(&fakes, &json!({ "displayName": "Mallory" }), None).await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    assert_eq!(fakes.profiles.get(alice()).unwrap().display_name, "Alice");
}
