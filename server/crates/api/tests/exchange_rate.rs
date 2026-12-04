//! HTTP behaviour of the exchange rate route, with the ECB's rates of
//! Friday, 30 October 2026 in memory.

mod support;

use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};

async fn get(query: &str, authorization: Option<&str>) -> Response<Body> {
    let mut builder = Request::builder()
        .method(Method::GET)
        .uri(format!("/api/v1/exchange-rates?{query}"));
    if let Some(authorization) = authorization {
        builder = builder.header(header::AUTHORIZATION, authorization);
    }
    Fakes::new()
        .send(builder.body(Body::empty()).unwrap())
        .await
}

/// Asserts a problem response and returns its `code`.
async fn problem_code(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    json_body(response).await["code"].clone()
}

#[tokio::test]
async fn tells_the_rate_and_the_day_it_is_from() {
    let response = get("from=GBP&to=EUR&date=2026-11-01", Some("Bearer good")).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "from": "GBP",
            "to": "EUR",
            "rate": "1.1993283761",
            "publishedOn": "2026-10-30",
        })
    );
}

#[tokio::test]
async fn crosses_rates_between_other_currencies() {
    let response = get("from=USD&to=CHF&date=2026-10-30", Some("Bearer good")).await;
    assert_eq!(response.status(), StatusCode::OK);
    // 0.9194 / 1.1172
    assert_eq!(json_body(response).await["rate"], "0.8229502327");
}

#[tokio::test]
async fn says_when_it_has_no_rate() {
    for query in [
        "from=VND&to=EUR&date=2026-11-01",
        "from=USD&to=EUR&date=2026-10-20",
    ] {
        let response = get(query, Some("Bearer good")).await;
        assert_eq!(
            problem_code(response, StatusCode::NOT_FOUND).await,
            "exchange_rate_unavailable",
            "{query}"
        );
    }
}

#[tokio::test]
async fn refuses_unknown_or_equal_currencies_and_malformed_queries() {
    for query in [
        "from=usd&to=EUR&date=2026-11-01",
        "from=USD&to=XXX&date=2026-11-01",
    ] {
        let response = get(query, Some("Bearer good")).await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            "unknown_currency"
        );
    }
    for query in [
        "from=EUR&to=EUR&date=2026-11-01",
        "from=USD&to=USD&date=2026-11-01",
    ] {
        let response = get(query, Some("Bearer good")).await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            "same_currency"
        );
    }
    for query in [
        "from=USD&to=EUR",
        "from=USD&to=EUR&date=1.11.2026",
        "from=USD&to=EUR&date=2026-11-01&base=CHF",
    ] {
        let response = get(query, Some("Bearer good")).await;
        assert_eq!(response.status(), StatusCode::BAD_REQUEST, "{query}");
    }
}

#[tokio::test]
async fn needs_a_signed_in_user() {
    let response = get("from=USD&to=EUR&date=2026-11-01", None).await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}
