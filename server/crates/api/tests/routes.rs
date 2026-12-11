//! HTTP behaviour of the API router, tested through its public interface
//! with fake ports.

mod support;

use axum::body::{Body, to_bytes};
use axum::http::{Request, Response, StatusCode, header};
use serde_json::json;
use support::{Fakes, header_of, json_body};

async fn get(path: &str, authorization: Option<&str>) -> Response<Body> {
    let mut request = Request::get(path);
    if let Some(value) = authorization {
        request = request.header(header::AUTHORIZATION, value);
    }
    Fakes::new()
        .send(request.body(Body::empty()).unwrap())
        .await
}

#[tokio::test]
async fn healthz_returns_ok() {
    let response = get("/healthz", None).await;
    assert_eq!(response.status(), StatusCode::OK);
    let body = to_bytes(response.into_body(), 64).await.unwrap();
    assert_eq!(&body[..], b"ok");
}

#[tokio::test]
async fn me_returns_the_signed_in_user() {
    let response = get("/api/v1/me", Some("Bearer good")).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "id": "00000000-0000-0000-0000-000000000001",
            "displayName": "Alice",
            "email": "alice@example.com",
            "locale": "de",
            "defaultCurrency": "EUR",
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
}

#[tokio::test]
async fn the_bearer_scheme_is_case_insensitive() {
    let response = get("/api/v1/me", Some("bearer good")).await;
    assert_eq!(response.status(), StatusCode::OK);
}

#[tokio::test]
async fn me_without_a_token_asks_for_one() {
    for authorization in [None, Some("Basic YWxpY2U6c2VjcmV0"), Some("Bearer ")] {
        let response = get("/api/v1/me", authorization).await;
        assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
        assert_eq!(
            header_of(&response, header::CONTENT_TYPE),
            "application/problem+json"
        );
        assert_eq!(
            header_of(&response, header::WWW_AUTHENTICATE),
            r#"Bearer realm="schplitt""#
        );
        assert_eq!(json_body(response).await["status"], 401);
    }
}

#[tokio::test]
async fn me_with_a_bad_token_says_so() {
    let response = get("/api/v1/me", Some("Bearer forged")).await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    assert!(header_of(&response, header::WWW_AUTHENTICATE).contains(r#"error="invalid_token""#));
    assert_eq!(json_body(response).await["title"], "Invalid access token");
}

#[tokio::test]
async fn me_reports_an_unavailable_provider() {
    let response = get("/api/v1/me", Some("Bearer down")).await;
    assert_eq!(response.status(), StatusCode::SERVICE_UNAVAILABLE);
}

#[tokio::test]
async fn wrong_methods_are_problems_with_allow() {
    let request = Request::post("/api/v1/me").body(Body::empty()).unwrap();
    let response = Fakes::new().send(request).await;
    assert_eq!(response.status(), StatusCode::METHOD_NOT_ALLOWED);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    assert!(header_of(&response, header::ALLOW).contains("GET"));
}

#[tokio::test]
async fn unknown_api_paths_are_problems_not_the_web_app() {
    let response = get("/api/v1/nothing-here", None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
}
