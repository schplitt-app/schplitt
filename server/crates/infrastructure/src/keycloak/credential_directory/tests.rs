//! Credentials from a fake Keycloak.

use axum::extract::Path;
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use serde_json::json;

use super::*;
use crate::keycloak::KeycloakAccountsConfig;

const ID: &str = "0198f1f0-0000-7000-8000-000000000001";

/// A fake Keycloak that knows the credentials of "alice".
async fn start() -> KeycloakAccounts {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let app = Router::new()
        .route(
            "/realms/schplitt/protocol/openid-connect/token",
            post(async || Json(json!({"access_token": "service-token"}))),
        )
        .route(
            "/admin/realms/schplitt/users/{id}/credentials",
            get(
                async |headers: HeaderMap, Path(id): Path<String>| -> Response {
                    if headers["authorization"] != "Bearer service-token" {
                        return StatusCode::UNAUTHORIZED.into_response();
                    }
                    if id != "alice" {
                        return StatusCode::NOT_FOUND.into_response();
                    }
                    Json(json!([
                        {"id": "0198f1f0-0000-7000-8000-000000000002", "type": "password",
                         "createdDate": 1},
                        {"id": ID, "type": "webauthn-passwordless", "userLabel": "Handy",
                         "createdDate": 1_797_690_000_000_i64, "credentialData": "{}"},
                        {"id": "0198f1f0-0000-7000-8000-000000000003",
                         "type": "webauthn-passwordless", "userLabel": " "},
                        {"id": "0198f1f0-0000-7000-8000-000000000004", "type": "otp",
                         "userLabel": "Aegis"},
                        {"id": "0198f1f0-0000-7000-8000-000000000005", "type": "webauthn"},
                    ]))
                    .into_response()
                },
            ),
        );
    let issuer = format!("http://{}/realms/schplitt", listener.local_addr().unwrap());
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    KeycloakAccounts::new(KeycloakAccountsConfig {
        issuer,
        client_id: "schplitt-accounts".to_owned(),
        client_secret: "secret".to_owned(),
    })
    .unwrap()
}

fn identity(keycloak: &KeycloakAccounts, subject: &str) -> ProviderIdentity {
    ProviderIdentity {
        issuer: keycloak.issuer.clone(),
        subject: subject.to_owned(),
    }
}

#[tokio::test]
async fn lists_how_the_user_can_sign_in() {
    let keycloak = start().await;
    let credentials = keycloak
        .credentials(&identity(&keycloak, "alice"))
        .await
        .unwrap()
        .unwrap();
    assert!(credentials.has_password);
    assert_eq!(credentials.totp_apps.len(), 1);
    assert_eq!(credentials.totp_apps[0].name.as_deref(), Some("Aegis"));
    let passkeys = credentials.passkeys;
    assert_eq!(passkeys.len(), 2);
    assert_eq!(passkeys[0].id.to_string(), ID);
    assert_eq!(passkeys[0].name.as_deref(), Some("Handy"));
    assert_eq!(passkeys[0].created_at.unwrap().timestamp(), 1_797_690_000);
    assert_eq!(passkeys[1].name, None);
    assert_eq!(passkeys[1].created_at, None);
}

#[tokio::test]
async fn reports_refusals_and_leaves_other_providers_alone() {
    let keycloak = start().await;
    assert!(
        keycloak
            .credentials(&identity(&keycloak, "bob"))
            .await
            .is_err()
    );
    let elsewhere = ProviderIdentity {
        issuer: "https://other.example".to_owned(),
        subject: "alice".to_owned(),
    };
    assert_eq!(keycloak.credentials(&elsewhere).await.unwrap(), None);
}

#[tokio::test]
async fn deletes_through_keycloaks_own_page() {
    let keycloak = start().await;
    assert_eq!(
        keycloak.deletion(Uuid::parse_str(ID).unwrap()).pairs(),
        [("kc_action".to_owned(), format!("delete_credential:{ID}"))]
    );
}
