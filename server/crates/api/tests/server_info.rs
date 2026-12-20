//! HTTP behaviour of `GET /api/v1/server-info`. The fake verifier signs
//! every request with "Bearer good" in as Alice.

mod support;

use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use serde_json::json;
use support::{Fakes, json_body};

#[tokio::test]
async fn tells_signed_in_users_the_version() {
    let request = Request::get("/api/v1/server-info")
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::empty())
        .unwrap();

    let response = Fakes::new().send(request).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({ "version": env!("CARGO_PKG_VERSION") })
    );
}

#[tokio::test]
async fn needs_a_signed_in_user() {
    let request = Request::get("/api/v1/server-info")
        .body(Body::empty())
        .unwrap();

    assert_eq!(
        Fakes::new().send(request).await.status(),
        StatusCode::UNAUTHORIZED
    );
}
