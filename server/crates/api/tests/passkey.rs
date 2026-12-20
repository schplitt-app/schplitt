//! HTTP behaviour of `GET /api/v1/me/passkeys`.

mod support;

use std::sync::Arc;
use std::sync::atomic::Ordering;

use application::use_cases::ListCredentials;
use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use serde_json::json;
use support::{Fakes, json_body};

fn list(token: Option<&str>) -> Request<Body> {
    let mut request = Request::get("/api/v1/me/passkeys");
    if let Some(token) = token {
        request = request.header(header::AUTHORIZATION, format!("Bearer {token}"));
    }
    request.body(Body::empty()).unwrap()
}

#[tokio::test]
async fn lists_the_users_passkeys_oldest_first() {
    let fakes = Fakes::new();
    let response = fakes.send(list(Some("good"))).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!([
            {
                "id": "00000000-0000-0000-0000-000000000001",
                "name": "Handy",
                "createdAt": "1970-01-01T00:16:40Z",
                "deletionParameters":
                    { "kc_action": "delete:00000000-0000-0000-0000-000000000001" },
            },
            {
                "id": "00000000-0000-0000-0000-000000000002",
                "name": "Laptop",
                "createdAt": "1970-01-01T00:33:20Z",
                "deletionParameters":
                    { "kc_action": "delete:00000000-0000-0000-0000-000000000002" },
            },
        ])
    );
}

#[tokio::test]
async fn asks_to_sign_in_and_tells_outages_and_other_providers_apart() {
    let fakes = Fakes::new();
    assert_eq!(
        fakes.send(list(None)).await.status(),
        StatusCode::UNAUTHORIZED
    );

    fakes.credentials.unavailable.store(true, Ordering::SeqCst);
    assert_eq!(
        fakes.send(list(Some("good"))).await.status(),
        StatusCode::SERVICE_UNAVAILABLE
    );

    let mut fakes = Fakes::new();
    fakes.state.list_credentials = Arc::new(ListCredentials::new(fakes.groups.clone(), None));
    assert_eq!(
        fakes.send(list(Some("good"))).await.status(),
        StatusCode::NOT_FOUND
    );
}
