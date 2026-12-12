//! `KeycloakAccounts` as the registry of AI apps' clients, against a fake
//! Keycloak.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use axum::extract::{Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::routing::{get, post};
use axum::{Json, Router};
use serde_json::{Value, json};

use super::*;
use crate::keycloak::KeycloakAccountsConfig;

const SPAM: &str = "06871b85-6396-4a2e-8983-e41e45767ac9";
const USED: &str = "1f0c3c2e-5b7d-4a8e-9b61-2d4e6f8a0c13";

#[derive(Default)]
struct Fake {
    clients: Vec<Value>,
    deleted: Vec<String>,
    delete_status: Option<StatusCode>,
}

fn authorized(headers: &HeaderMap) -> bool {
    headers["authorization"] == "Bearer service-token"
}

async fn start(fake: Fake) -> (KeycloakAccounts, Arc<Mutex<Fake>>) {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let fake = Arc::new(Mutex::new(fake));
    let clients = "/admin/realms/schplitt/clients";
    let app = Router::new()
        .route(
            "/realms/schplitt/protocol/openid-connect/token",
            post(async || Json(json!({"access_token": "service-token"}))),
        )
        .route(
            clients,
            get(
                async |State(fake): State<Arc<Mutex<Fake>>>,
                       headers: HeaderMap,
                       Query(query): Query<HashMap<String, usize>>| {
                    if !authorized(&headers) {
                        return Err(StatusCode::UNAUTHORIZED);
                    }
                    let fake = fake.lock().unwrap();
                    let page: Vec<Value> = fake
                        .clients
                        .iter()
                        .skip(query["first"])
                        .take(query["max"])
                        .cloned()
                        .collect();
                    Ok(Json(page))
                },
            ),
        )
        .route(
            &format!("{clients}/{{id}}/{{count}}"),
            get(
                async |headers: HeaderMap, Path((id, count)): Path<(String, String)>| {
                    if !authorized(&headers) {
                        return Err(StatusCode::UNAUTHORIZED);
                    }
                    let sessions =
                        u64::from(id == format!("id-{USED}") && count == "offline-session-count");
                    Ok(Json(json!({ "count": sessions })))
                },
            ),
        )
        .route(
            &format!("{clients}/{{id}}"),
            axum::routing::delete(
                async |State(fake): State<Arc<Mutex<Fake>>>,
                       headers: HeaderMap,
                       Path(id): Path<String>| {
                    if !authorized(&headers) {
                        return StatusCode::UNAUTHORIZED;
                    }
                    let mut fake = fake.lock().unwrap();
                    fake.deleted.push(id);
                    fake.delete_status.unwrap_or(StatusCode::NO_CONTENT)
                },
            ),
        )
        .with_state(fake.clone());
    let issuer = format!("http://{}/realms/schplitt", listener.local_addr().unwrap());
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    let accounts = KeycloakAccounts::new(KeycloakAccountsConfig {
        issuer,
        client_id: "schplitt-accounts".to_owned(),
        client_secret: "secret".to_owned(),
    })
    .unwrap();
    (accounts, fake)
}

fn client(client_id: &str, consent: bool, service_account: bool) -> Value {
    json!({
        "id": format!("id-{client_id}"),
        "clientId": client_id,
        "consentRequired": consent,
        "serviceAccountsEnabled": service_account,
    })
}

fn registered(client_id: &str) -> RegisteredAgentClient {
    RegisteredAgentClient {
        id: format!("id-{client_id}"),
        client_id: client_id.to_owned(),
    }
}

#[tokio::test]
async fn lists_only_clients_apps_registered_themselves_over_all_pages() {
    let mut clients = vec![
        client("schplitt-web", false, false),
        client("schplitt-accounts", false, true),
        client(
            "https://claude.ai/oauth/mcp-oauth-client-metadata",
            true,
            false,
        ),
        // A UUID, but without consent: an admin made it.
        client("9a4c6e1b-3d5f-4b7a-8c9e-0f1a2b3c4d5e", false, false),
    ];
    clients.extend((0..PAGE).map(|_| client("not-a-uuid", true, false)));
    clients.push(client(SPAM, true, false));
    let (accounts, _) = start(Fake {
        clients,
        ..Fake::default()
    })
    .await;
    assert_eq!(
        accounts.self_registered().await.unwrap(),
        [registered(SPAM)]
    );
}

#[tokio::test]
async fn counts_sessions_and_offline_sessions() {
    let (accounts, _) = start(Fake::default()).await;
    assert!(!accounts.signed_in(&registered(SPAM)).await.unwrap());
    assert!(accounts.signed_in(&registered(USED)).await.unwrap());
}

#[tokio::test]
async fn deletes_by_keycloaks_id_and_says_what_is_missing() {
    let (accounts, fake) = start(Fake::default()).await;
    accounts.delete(&registered(SPAM)).await.unwrap();
    assert_eq!(fake.lock().unwrap().deleted, [format!("id-{SPAM}")]);

    fake.lock().unwrap().delete_status = Some(StatusCode::NOT_FOUND);
    accounts.delete(&registered(SPAM)).await.unwrap();

    fake.lock().unwrap().delete_status = Some(StatusCode::FORBIDDEN);
    let error = accounts.delete(&registered(SPAM)).await.unwrap_err();
    assert!(error.0.contains("manage-clients"), "{error}");
}
