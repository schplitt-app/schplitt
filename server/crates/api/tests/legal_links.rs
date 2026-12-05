//! HTTP behaviour of `GET /api/v1/legal-links`.

mod support;

use api::LegalLinks;
use axum::body::Body;
use axum::http::{Request, StatusCode};
use serde_json::json;
use support::{Fakes, PRIVACY_POLICY_URL, json_body};

fn request() -> Request<Body> {
    Request::get("/api/v1/legal-links")
        .body(Body::empty())
        .unwrap()
}

#[tokio::test]
async fn tells_anyone_where_the_operators_pages_are() {
    let fakes = Fakes::new();

    let response = fakes.send(request()).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({ "privacyPolicyUrl": PRIVACY_POLICY_URL, "legalNoticeUrl": null })
    );
}

#[tokio::test]
async fn names_no_page_the_operator_left_out() {
    let mut fakes = Fakes::new();
    fakes.state.legal_links = LegalLinks::default();

    let response = fakes.send(request()).await;

    assert_eq!(
        json_body(response).await,
        json!({ "privacyPolicyUrl": null, "legalNoticeUrl": null })
    );
}
