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
async fn names_what_users_can_change_at_the_provider_if_set_up() {
    let fakes = Fakes::with_account_actions();
    let request = Request::get("/api/v1/auth-config")
        .body(Body::empty())
        .unwrap();

    let body = json_body(fakes.send(request).await).await;

    assert_eq!(body["addPasskeyParameters"], json!({ "kc_action": "add" }));
    assert_eq!(
        body["changePasswordParameters"],
        json!({ "kc_action": "password" })
    );
    assert_eq!(
        body["changeEmailParameters"],
        json!({ "kc_action": "email" })
    );
    assert_eq!(body["addTotpParameters"], json!({ "kc_action": "totp" }));
    assert_eq!(body["accountUrl"], "https://auth.example/account");
}
