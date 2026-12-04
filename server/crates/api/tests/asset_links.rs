//! HTTP behaviour of `GET /.well-known/assetlinks.json`.

mod support;

use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use serde_json::json;
use support::{ANDROID_CERT_FINGERPRINT, ANDROID_PACKAGE, Fakes, header_of, json_body};

fn request() -> Request<Body> {
    Request::get("/.well-known/assetlinks.json")
        .body(Body::empty())
        .unwrap()
}

#[tokio::test]
async fn vouches_for_the_android_app() {
    let response = Fakes::new().send(request()).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/json"
    );
    assert_eq!(
        json_body(response).await,
        json!([{
            "relation": ["delegate_permission/common.handle_all_urls"],
            "target": {
                "namespace": "android_app",
                "package_name": ANDROID_PACKAGE,
                "sha256_cert_fingerprints": [ANDROID_CERT_FINGERPRINT],
            },
        }])
    );
}

#[tokio::test]
async fn is_missing_without_an_app() {
    let mut fakes = Fakes::new();
    fakes.state.android_app = None;

    let response = fakes.send(request()).await;

    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn other_methods_get_a_problem() {
    let request = Request::post("/.well-known/assetlinks.json")
        .header(header::ORIGIN, support::PUBLIC_URL)
        .body(Body::empty())
        .unwrap();

    let response = Fakes::new().send(request).await;

    assert_eq!(response.status(), StatusCode::METHOD_NOT_ALLOWED);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
}
