//! `KeycloakAccounts` against a fake Keycloak.

use std::sync::{Arc, Mutex};

use axum::extract::{Path, State};
use axum::http::{HeaderMap, StatusCode};
use axum::routing::{delete, post};
use axum::{Form, Json, Router};
use serde_json::{Value, json};

use super::*;

/// What the fake saw: the token requests' forms and the deleted users.
#[derive(Default)]
struct Seen {
    grants: Vec<std::collections::HashMap<String, String>>,
    deleted: Vec<String>,
}

/// A fake Keycloak below `/auth`; DELETE answers `status`.
async fn start(status: StatusCode) -> (String, Arc<Mutex<Seen>>) {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let seen = Arc::new(Mutex::new(Seen::default()));
    let app = Router::new()
        .route(
            "/auth/realms/schplitt/protocol/openid-connect/token",
            post(
                async |State(seen): State<Arc<Mutex<Seen>>>,
                       Form(form): Form<std::collections::HashMap<String, String>>| {
                    seen.lock().unwrap().grants.push(form);
                    Json(json!({"access_token": "service-token", "token_type": "Bearer"}))
                },
            ),
        )
        .route(
            "/auth/admin/realms/schplitt/users/{id}",
            delete(
                async move |State(seen): State<Arc<Mutex<Seen>>>,
                            headers: HeaderMap,
                            Path(id): Path<String>| {
                    if headers["authorization"] != "Bearer service-token" {
                        return StatusCode::UNAUTHORIZED;
                    }
                    seen.lock().unwrap().deleted.push(id);
                    status
                },
            ),
        )
        .with_state(seen.clone());
    let issuer = format!(
        "http://{}/auth/realms/schplitt",
        listener.local_addr().unwrap()
    );
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    (issuer, seen)
}

fn accounts(issuer: &str) -> KeycloakAccounts {
    KeycloakAccounts::new(KeycloakAccountsConfig {
        issuer: issuer.to_owned(),
        client_id: "schplitt-accounts".to_owned(),
        client_secret: "secret".to_owned(),
    })
    .unwrap()
}

fn identity(issuer: &str) -> ProviderIdentity {
    ProviderIdentity {
        issuer: issuer.to_owned(),
        subject: "0b6e7e5c-1d7a-4f1e-9a51-6f1d2c9b1a00".to_owned(),
    }
}

#[tokio::test]
async fn deletes_the_user_with_the_service_accounts_token() {
    let (issuer, seen) = start(StatusCode::NO_CONTENT).await;
    accounts(&issuer).delete(&identity(&issuer)).await.unwrap();
    let seen = seen.lock().unwrap();
    assert_eq!(seen.deleted, [identity(&issuer).subject]);
    let grant = &seen.grants[0];
    let grant: Value = json!({
        "grant_type": grant["grant_type"],
        "client_id": grant["client_id"],
        "client_secret": grant["client_secret"],
    });
    assert_eq!(
        grant,
        json!({"grant_type": "client_credentials", "client_id": "schplitt-accounts",
               "client_secret": "secret"})
    );
}

#[tokio::test]
async fn a_user_who_is_gone_already_counts_as_deleted() {
    let (issuer, _) = start(StatusCode::NOT_FOUND).await;
    accounts(&issuer).delete(&identity(&issuer)).await.unwrap();
}

#[tokio::test]
async fn a_refusal_is_an_error() {
    let (issuer, _) = start(StatusCode::FORBIDDEN).await;
    let error = accounts(&issuer)
        .delete(&identity(&issuer))
        .await
        .unwrap_err();
    assert!(error.0.contains("403"), "{error}");
}

#[tokio::test]
async fn an_unreachable_keycloak_is_an_error() {
    // A port that was free a moment ago refuses the connection.
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let issuer = format!("http://{}/realms/schplitt", listener.local_addr().unwrap());
    drop(listener);
    assert!(accounts(&issuer).delete(&identity(&issuer)).await.is_err());
}

#[test]
fn only_users_of_its_realm_are_its_own() {
    let accounts = accounts("https://auth.example/realms/schplitt");
    assert!(accounts.manages(&identity("https://auth.example/realms/schplitt")));
    assert!(!accounts.manages(&identity("https://accounts.google.com")));
}

#[test]
fn the_issuer_must_name_a_realm() {
    for issuer in [
        "https://auth.example",
        "https://auth.example/schplitt",
        "ftp://auth.example/realms/schplitt",
        "not a url",
    ] {
        let result = KeycloakAccounts::new(KeycloakAccountsConfig {
            issuer: issuer.to_owned(),
            client_id: "c".to_owned(),
            client_secret: "s".to_owned(),
        });
        assert!(
            matches!(result, Err(KeycloakSetupError::InvalidIssuer(_))),
            "{issuer}"
        );
    }
}

#[test]
fn the_admin_api_lives_next_to_the_realms() {
    let accounts = accounts("https://auth.example/kc/realms/schplitt/");
    assert_eq!(
        accounts.users_url.as_str(),
        "https://auth.example/kc/admin/realms/schplitt/users"
    );
    assert_eq!(
        accounts.token_url.as_str(),
        "https://auth.example/kc/realms/schplitt/protocol/openid-connect/token"
    );
}
