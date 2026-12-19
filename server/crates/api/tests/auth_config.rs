//! HTTP behaviour of `GET /api/v1/auth-config`.

mod support;

use axum::body::Body;
use axum::http::{Request, StatusCode};
use serde_json::json;
use support::{Fakes, ISSUER, json_body};

#[tokio::test]
async fn tells_anyone_where_the_app_signs_in() {
    let fakes = Fakes::new();
    let request = Request::get("/api/v1/auth-config")
        .body(Body::empty())
        .unwrap();

    let response = fakes.send(request).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "issuer": ISSUER,
            "clientId": "schplitt-app",
            "scopes": ["openid", "offline_access"],
            "resourceIndicator": false,
        })
    );
}

#[tokio::test]
async fn names_the_parameters_for_adding_a_passkey_if_set_up() {
    let fakes = Fakes::with_passkeys();
    let request = Request::get("/api/v1/auth-config")
        .body(Body::empty())
        .unwrap();

    let body = json_body(fakes.send(request).await).await;

    assert_eq!(body["addPasskeyParameters"], json!({ "kc_action": "add" }));
}
