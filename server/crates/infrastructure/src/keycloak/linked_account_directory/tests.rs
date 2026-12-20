//! Linked accounts from a fake Keycloak.

use std::sync::{Arc, Mutex};

use axum::extract::{Path, State};
use axum::routing::{delete, get, post};
use axum::{Json, Router};
use serde_json::json;

use super::*;
use crate::keycloak::KeycloakAccountsConfig;

type Unlinked = Arc<Mutex<Vec<String>>>;

/// A fake Keycloak where "alice" has a Google account.
async fn start() -> (KeycloakAccounts, Unlinked) {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let unlinked = Unlinked::default();
    let app = Router::new()
        .route(
            "/realms/schplitt/protocol/openid-connect/token",
            post(async || Json(json!({"access_token": "service-token"}))),
        )
        .route(
            "/admin/realms/schplitt/identity-provider/instances",
            get(async || {
                Json(json!([
                    {"alias": "google", "displayName": "Google", "enabled": true},
                    {"alias": "github", "displayName": "", "enabled": true},
                    {"alias": "off", "enabled": false},
                    {"alias": "link-only", "enabled": true, "linkOnly": true},
                    {"alias": "hidden", "enabled": true, "hideOnLogin": true},
                    {"alias": "with space", "enabled": true},
                ]))
            }),
        )
        .route(
            "/admin/realms/schplitt/users/alice/federated-identity",
            get(async || {
                Json(json!([{"identityProvider": "google", "userId": "1",
                             "userName": "alice@gmail.example"}]))
            }),
        )
        .route(
            "/admin/realms/schplitt/users/alice/federated-identity/{alias}",
            delete(
                async |State(unlinked): State<Unlinked>, Path(alias): Path<String>| {
                    let status = match alias.as_str() {
                        "google" => StatusCode::NO_CONTENT,
                        "gone" => StatusCode::NOT_FOUND,
                        _ => StatusCode::FORBIDDEN,
                    };
                    unlinked.lock().unwrap().push(alias);
                    status
                },
            ),
        )
        .with_state(unlinked.clone());
    let issuer = format!("http://{}/realms/schplitt", listener.local_addr().unwrap());
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    let keycloak = KeycloakAccounts::new(KeycloakAccountsConfig {
        issuer,
        client_id: "schplitt-accounts".to_owned(),
        client_secret: "secret".to_owned(),
    })
    .unwrap();
    (keycloak, unlinked)
}

fn identity(issuer: &str) -> ProviderIdentity {
    ProviderIdentity {
        issuer: issuer.to_owned(),
        subject: "alice".to_owned(),
    }
}

#[tokio::test]
async fn lists_the_login_providers_that_are_on() {
    let (keycloak, _) = start().await;
    let providers = keycloak.login_providers().await.unwrap();
    let names: Vec<_> = providers
        .iter()
        .map(|p| (p.alias.as_str(), p.name.as_str()))
        .collect();
    assert_eq!(names, [("google", "Google"), ("github", "github")]);
}

#[tokio::test]
async fn lists_and_removes_the_users_links() {
    let (keycloak, unlinked) = start().await;
    let alice = identity(&keycloak.issuer);
    assert_eq!(
        keycloak.links(&alice).await.unwrap().unwrap(),
        [AccountLink {
            provider: "google".to_owned(),
            account: Some("alice@gmail.example".to_owned()),
        }]
    );
    keycloak.unlink(&alice, "google").await.unwrap();
    keycloak.unlink(&alice, "gone").await.unwrap();
    assert!(keycloak.unlink(&alice, "refused").await.is_err());
    assert_eq!(*unlinked.lock().unwrap(), ["google", "gone", "refused"]);

    let elsewhere = identity("https://other.example");
    assert_eq!(keycloak.links(&elsewhere).await.unwrap(), None);
}

#[tokio::test]
async fn links_through_keycloaks_own_page() {
    let (keycloak, _) = start().await;
    assert_eq!(
        keycloak.linking("google").pairs(),
        [("kc_action".to_owned(), "idp_link:google".to_owned())]
    );
}
