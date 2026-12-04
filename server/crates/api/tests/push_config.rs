//! HTTP behaviour of `GET /api/v1/push-config`. The fake verifier signs
//! every request with "Bearer good" in as Alice.

mod support;

use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use serde_json::json;
use support::{Fakes, VAPID_PUBLIC_KEY, json_body};

#[tokio::test]
async fn tells_signed_in_users_how_notifications_are_delivered() {
    let fakes = Fakes::new();
    let request = Request::get("/api/v1/push-config")
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::empty())
        .unwrap();

    let response = fakes.send(request).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({ "transports": ["unifiedpush"], "vapidPublicKey": VAPID_PUBLIC_KEY })
    );
}

#[tokio::test]
async fn needs_a_signed_in_user() {
    let fakes = Fakes::new();
    let request = Request::get("/api/v1/push-config")
        .body(Body::empty())
        .unwrap();

    assert_eq!(fakes.send(request).await.status(), StatusCode::UNAUTHORIZED);
}
