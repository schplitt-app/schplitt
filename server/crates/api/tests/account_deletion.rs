//! `GET /api/v1/me/deletion` and `DELETE /api/v1/me`: users delete their
//! account (ADR 0004).

mod support;

use std::sync::atomic::Ordering;

use application::ports::NewGroup;
use application::testing::user;
use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use domain::{Currency, GroupId, GroupPermissions, Name, Role};
use serde_json::json;
use support::{Fakes, PUBLIC_URL, json_body, set_cookies};

const SESSION_COOKIE: &str = "__Host-schplitt_session";

/// A group named `name` that Alice owns alone.
fn group(fakes: &Fakes, name: &str) -> GroupId {
    fakes
        .groups
        .seed(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse(name).unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions: GroupPermissions::default(),
                categories: Vec::new(),
            },
            &user(1, "Alice"),
        )
        .group
        .id
}

fn request(method: &str, path: &str) -> Request<Body> {
    Request::builder()
        .method(method)
        .uri(path)
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::empty())
        .unwrap()
}

#[tokio::test]
async fn the_preview_names_groups_deleted_and_groups_in_the_way() {
    let fakes = Fakes::new();
    let solo = group(&fakes, "Solo");
    let trip = group(&fakes, "Trip");
    fakes.groups.add_user(trip, &user(2, "Bob"), Role::Member);

    let response = fakes.send(request("GET", "/api/v1/me/deletion")).await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "deletedGroups": [{ "id": solo.as_uuid(), "name": "Solo" }],
            "blockingGroups": [{ "id": trip.as_uuid(), "name": "Trip" }],
            "providerAccount": true,
        })
    );
}

#[tokio::test]
async fn the_only_owner_cannot_delete_the_account() {
    let fakes = Fakes::new();
    let trip = group(&fakes, "Trip");
    fakes.groups.add_user(trip, &user(2, "Bob"), Role::Member);

    let response = fakes.send(request("DELETE", "/api/v1/me")).await;

    assert_eq!(response.status(), StatusCode::CONFLICT);
    assert_eq!(json_body(response).await["code"], "sole_owner");
    assert_eq!(fakes.provider_accounts.deleted(), []);
}

#[tokio::test]
async fn deleting_ends_the_session_and_the_account_at_the_provider() {
    let fakes = Fakes::new();
    let trip = group(&fakes, "Trip");
    fakes.groups.add_user(trip, &user(2, "Bob"), Role::Owner);

    let token = fakes.sessions.sign_in_alice().await;
    let request = Request::delete("/api/v1/me")
        .header(header::COOKIE, format!("{SESSION_COOKIE}={token}"))
        .header(header::ORIGIN, PUBLIC_URL)
        .body(Body::empty())
        .unwrap();
    let response = fakes.send(request).await;

    assert_eq!(response.status(), StatusCode::OK);
    let cookies = set_cookies(&response);
    assert_eq!(cookies.len(), 1);
    assert!(cookies[0].contains("Max-Age=0"), "{cookies:?}");
    assert_eq!(
        json_body(response).await,
        json!({ "providerAccount": true })
    );
    assert_eq!(fakes.provider_accounts.deleted().len(), 1);
    let alice = fakes.groups.group_now(trip).members[0].clone();
    assert_eq!((alice.user, alice.display_name.as_str()), (None, "Alice"));
}

#[tokio::test]
async fn an_unavailable_provider_deletes_nothing() {
    let fakes = Fakes::new();
    let solo = group(&fakes, "Solo");
    fakes
        .provider_accounts
        .unavailable
        .store(true, Ordering::SeqCst);

    let response = fakes.send(request("DELETE", "/api/v1/me")).await;

    assert_eq!(response.status(), StatusCode::SERVICE_UNAVAILABLE);
    assert_eq!(fakes.groups.group_now(solo).members.len(), 1);
}

#[tokio::test]
async fn strangers_are_asked_to_sign_in() {
    let fakes = Fakes::new();
    for (method, path) in [("GET", "/api/v1/me/deletion"), ("DELETE", "/api/v1/me")] {
        let request = Request::builder()
            .method(method)
            .uri(path)
            .body(Body::empty())
            .unwrap();
        assert_eq!(fakes.send(request).await.status(), StatusCode::UNAUTHORIZED);
    }
}
