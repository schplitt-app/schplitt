//! HTTP behaviour of `/api/v1/me/linked-accounts`. "Bearer good" is Alice,
//! "Bearer good-fresh" Alice right after signing in at the provider.

mod support;

use std::sync::Arc;
use std::sync::atomic::Ordering;

use application::use_cases::LinkedAccounts;
use axum::body::Body;
use axum::http::{Method, Request, StatusCode, header};
use serde_json::json;
use support::{Fakes, json_body};

const PATH: &str = "/api/v1/me/linked-accounts";

fn request(method: Method, path: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(method)
        .uri(path)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

#[tokio::test]
async fn lists_every_login_provider_with_the_users_account() {
    let fakes = Fakes::new();
    let response = fakes.send(request(Method::GET, PATH, "good")).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!([
            {
                "provider": "google",
                "name": "Google",
                "linked": true,
                "account": "me@google.example",
                "canUnlink": true,
                "linkParameters": { "kc_action": "link:google" },
                "unlinkParameters": { "max_age": "300" },
            },
            {
                "provider": "github",
                "name": "GitHub",
                "linked": false,
                "account": null,
                "canUnlink": false,
                "linkParameters": { "kc_action": "link:github" },
                "unlinkParameters": { "max_age": "300" },
            },
        ])
    );
}

#[tokio::test]
async fn unlinks_only_right_after_signing_in() {
    let fakes = Fakes::new();
    let google = format!("{PATH}/google");

    let stale = fakes.send(request(Method::DELETE, &google, "good")).await;
    assert_eq!(stale.status(), StatusCode::FORBIDDEN);
    assert_eq!(json_body(stale).await["code"], "stale_sign_in");

    let fresh = || request(Method::DELETE, &google, "good-fresh");
    assert_eq!(fakes.send(fresh()).await.status(), StatusCode::NO_CONTENT);
    assert!(fakes.linked_accounts.linked.lock().unwrap().is_empty());
    assert_eq!(fakes.send(fresh()).await.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn keeps_the_only_way_to_sign_in() {
    let fakes = Fakes::new();
    fakes.credentials.none.store(true, Ordering::SeqCst);
    let response = fakes
        .send(request(
            Method::DELETE,
            &format!("{PATH}/google"),
            "good-fresh",
        ))
        .await;
    assert_eq!(response.status(), StatusCode::CONFLICT);
    assert_eq!(json_body(response).await["code"], "last_sign_in_method");
}

#[tokio::test]
async fn tells_outages_and_other_providers_apart() {
    let mut fakes = Fakes::new();
    fakes
        .linked_accounts
        .unavailable
        .store(true, Ordering::SeqCst);
    let list = || request(Method::GET, PATH, "good");
    assert_eq!(
        fakes.send(list()).await.status(),
        StatusCode::SERVICE_UNAVAILABLE
    );

    fakes.state.linked_accounts = Arc::new(LinkedAccounts::new(fakes.groups.clone(), None));
    assert_eq!(fakes.send(list()).await.status(), StatusCode::NOT_FOUND);
}
