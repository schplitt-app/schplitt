//! HTTP behaviour of `GET /api/v1/currencies`.

mod support;

use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use serde_json::json;
use support::{Fakes, json_body};

#[tokio::test]
async fn lists_currencies_with_their_decimals_without_signing_in() {
    let fakes = Fakes::new();
    let request = Request::get("/api/v1/currencies")
        .body(Body::empty())
        .unwrap();

    let response = fakes.send(request).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        response.headers()[header::CACHE_CONTROL],
        "public, max-age=86400"
    );
    let body = json_body(response).await;
    let currencies = body.as_array().unwrap();
    assert!(currencies.contains(&json!({ "code": "EUR", "minorUnits": 2 })));
    assert!(currencies.contains(&json!({ "code": "JPY", "minorUnits": 0 })));
    assert!(currencies.contains(&json!({ "code": "KWD", "minorUnits": 3 })));
    let codes: Vec<&str> = currencies
        .iter()
        .map(|currency| currency["code"].as_str().unwrap())
        .collect();
    assert!(codes.is_sorted());
}
