//! HTTP behaviour of the MCP endpoint for AI agents (ADR 0012), with
//! groups in memory. The fake agent verifier signs "Bearer agent" in as
//! Alice, from an app she let in; the app's token "good" does not count
//! there.

mod support;

use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::ActingAgent;
use serde_json::{Value, json};
use support::{Fakes, ISSUER, MCP_URL, header_of, json_body};

const PROTOCOL: &str = "2025-11-25";

fn rpc(token: Option<&str>, body: &Value) -> Request<Body> {
    let mut builder = Request::builder()
        .method(Method::POST)
        .uri("/mcp")
        .header(header::HOST, "schplitt.example")
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::ACCEPT, "application/json, text/event-stream")
        .header("mcp-protocol-version", PROTOCOL);
    if let Some(token) = token {
        builder = builder.header(header::AUTHORIZATION, format!("Bearer {token}"));
    }
    builder.body(Body::from(body.to_string())).unwrap()
}

async fn call(fakes: &Fakes, token: &str, method: &str, params: Value) -> Value {
    let response = fakes
        .send(rpc(
            Some(token),
            &json!({ "jsonrpc": "2.0", "id": 1, "method": method, "params": params }),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    json_body(response).await
}

async fn tool(fakes: &Fakes, name: &str, arguments: Value) -> (bool, Value) {
    tool_as(fakes, "agent", name, arguments).await
}

async fn tool_as(fakes: &Fakes, token: &str, name: &str, arguments: Value) -> (bool, Value) {
    let body = call(
        fakes,
        token,
        "tools/call",
        json!({ "name": name, "arguments": arguments }),
    )
    .await;
    let result = &body["result"];
    let text = result["content"][0]["text"].as_str().unwrap();
    (
        result["isError"].as_bool().unwrap_or(false),
        serde_json::from_str(text).unwrap(),
    )
}

/// A group of Alice's, created through the API.
async fn create_group(fakes: &Fakes, body: Value) -> Value {
    let response = fakes
        .send(
            Request::post("/api/v1/groups")
                .header(header::AUTHORIZATION, "Bearer good")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(body.to_string()))
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    json_body(response).await
}

/// A request to Alice's AI settings with the app's token.
fn settings(method: Method, path: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(format!("/api/v1/me/ai{path}"))
        .header(header::AUTHORIZATION, "Bearer good");
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string())),
        None => builder.body(Body::empty()),
    }
    .unwrap()
}

/// An expense of `amount` euros Alice paid and shares alone.
fn expense(group: &Value, amount: &str) -> Value {
    json!({
        "groupId": group["id"],
        "title": "Pizza",
        "spentOn": "2026-12-12",
        "amount": amount,
        "currency": "EUR",
        "payers": [{ "memberId": group["me"], "amount": amount }],
        "split": "equal",
        "shares": [{ "memberId": group["me"] }],
    })
}

fn challenge(response: &Response<Body>) -> &str {
    header_of(response, header::WWW_AUTHENTICATE)
}

#[tokio::test]
async fn publishes_where_agents_sign_in() {
    let fakes = Fakes::new();
    let response = fakes
        .send(
            Request::get("/.well-known/oauth-protected-resource/mcp")
                .body(Body::empty())
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "resource": MCP_URL,
            "authorization_servers": [ISSUER],
            "scopes_supported": ["schplitt:agent"],
            "bearer_methods_supported": ["header"],
            "resource_name": "Schplitt",
        })
    );
}

#[tokio::test]
async fn sends_agents_without_a_valid_token_to_sign_in() {
    let fakes = Fakes::new();
    let ping = json!({ "jsonrpc": "2.0", "id": 1, "method": "tools/list" });
    let metadata = "https://schplitt.example/.well-known/oauth-protected-resource/mcp";

    let response = fakes.send(rpc(None, &ping)).await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    assert_eq!(
        challenge(&response),
        format!(r#"Bearer resource_metadata="{metadata}", scope="schplitt:agent""#)
    );

    // The app's token is not meant for agents.
    let response = fakes.send(rpc(Some("good"), &ping)).await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    assert_eq!(
        challenge(&response),
        format!(
            r#"Bearer resource_metadata="{metadata}", scope="schplitt:agent", error="invalid_token""#
        )
    );

    let response = fakes.send(rpc(Some("down"), &ping)).await;
    assert_eq!(response.status(), StatusCode::SERVICE_UNAVAILABLE);
}

#[tokio::test]
async fn the_rest_api_refuses_agent_tokens() {
    let fakes = Fakes::new();
    let response = fakes
        .send(
            Request::get("/api/v1/groups")
                .header(header::AUTHORIZATION, "Bearer agent")
                .body(Body::empty())
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn offers_only_reading_and_recording_tools() {
    let fakes = Fakes::new();
    let body = call(
        &fakes,
        "agent",
        "initialize",
        json!({
            "protocolVersion": PROTOCOL,
            "capabilities": {},
            "clientInfo": { "name": "test", "version": "1" },
        }),
    )
    .await;
    assert_eq!(body["result"]["serverInfo"]["name"], "schplitt");
    assert!(body["result"]["capabilities"]["tools"].is_object());

    let body = call(&fakes, "agent", "tools/list", json!({})).await;
    let mut names: Vec<&str> = body["result"]["tools"]
        .as_array()
        .unwrap()
        .iter()
        .map(|tool| tool["name"].as_str().unwrap())
        .collect();
    names.sort_unstable();
    assert_eq!(
        names,
        [
            "create_expense",
            "create_payment",
            "get_balances",
            "get_expense",
            "get_group",
            "get_payment",
            "list_categories",
            "list_entries",
            "list_groups",
            "update_expense",
            "update_payment",
        ]
    );
}

#[tokio::test]
async fn records_and_changes_an_expense_for_the_user() {
    let fakes = Fakes::new();
    // Both start at `add`; changing needs more from the user and the group.
    let trip = create_group(
        &fakes,
        json!({ "name": "Trip", "baseCurrency": "EUR", "aiAccess": "editAll" }),
    )
    .await;
    let response = fakes
        .send(settings(
            Method::PATCH,
            "",
            Some(json!({ "access": "editOwn" })),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    let group_id = trip["id"].clone();
    let alice = trip["me"].clone();

    let (failed, groups) = tool(&fakes, "list_groups", json!({})).await;
    assert!(!failed);
    assert_eq!(groups[0]["name"], "Trip");

    let dinner = json!({
        "groupId": group_id,
        "title": "Pizza",
        "spentOn": "2026-12-12",
        "amount": "42.50",
        "currency": "EUR",
        "payers": [{ "memberId": alice, "amount": "42.50" }],
        "split": "equal",
        "shares": [{ "memberId": alice }],
    });
    let (failed, expense) = tool(&fakes, "create_expense", dinner.clone()).await;
    assert!(!failed, "{expense}");
    assert_eq!(expense["amount"], 4250);
    assert_eq!(expense["title"], "Pizza");

    let mut change = dinner;
    change["expenseId"] = expense["id"].clone();
    change["version"] = expense["version"].clone();
    change["amount"] = json!("40");
    change["payers"][0]["amount"] = json!("40");
    let (failed, changed) = tool(&fakes, "update_expense", change.clone()).await;
    assert!(!failed, "{changed}");
    assert_eq!(changed["amount"], 4000);
    // Both writes carry the app for the activity log.
    let agents = fakes.groups.agents.lock().unwrap().clone();
    assert_eq!(agents.len(), 2);
    assert!(
        agents
            .iter()
            .all(|agent| matches!(agent, Some(ActingAgent::App { .. }))),
        "{agents:?}"
    );

    // The old version is outdated now: the API's conflict, as a tool error.
    let (failed, problem) = tool(&fakes, "update_expense", change).await;
    assert!(failed);
    assert_eq!(problem["code"], "version_conflict");

    let (failed, problem) = tool(
        &fakes,
        "get_balances",
        json!({ "groupId": "00000000-0000-0000-0000-000000000000" }),
    )
    .await;
    assert!(failed);
    assert_eq!(problem["status"], 404);
}

#[tokio::test]
async fn reports_amounts_it_cannot_read() {
    let fakes = Fakes::new();
    let trip = create_group(&fakes, json!({ "name": "Trip", "baseCurrency": "EUR" })).await;
    let (failed, problem) = tool(
        &fakes,
        "create_payment",
        json!({
            "groupId": trip["id"],
            "fromMemberId": "00000000-0000-0000-0000-000000000001",
            "toMemberId": "00000000-0000-0000-0000-000000000002",
            "amount": "1,000.00",
            "currency": "EUR",
            "paidOn": "2026-12-12",
        }),
    )
    .await;
    assert!(failed);
    assert_eq!(problem["code"], "invalid_amount");
}

#[tokio::test]
async fn leaves_out_groups_closed_to_ai_agents() {
    let fakes = Fakes::new();
    let open = create_group(&fakes, json!({ "name": "Trip", "baseCurrency": "EUR" })).await;
    let closed = create_group(
        &fakes,
        json!({ "name": "Family", "baseCurrency": "EUR", "aiAccess": "none" }),
    )
    .await;
    assert_eq!(open["aiAccess"], "add");
    assert_eq!(closed["aiAccess"], "none");

    let (_, groups) = tool(&fakes, "list_groups", json!({})).await;
    let names: Vec<&str> = groups
        .as_array()
        .unwrap()
        .iter()
        .map(|group| group["name"].as_str().unwrap())
        .collect();
    assert_eq!(names, ["Trip"]);

    for name in [
        "get_group",
        "get_balances",
        "list_entries",
        "list_categories",
    ] {
        let (failed, problem) = tool(&fakes, name, json!({ "groupId": closed["id"] })).await;
        assert!(failed, "{name}");
        assert_eq!(problem["status"], 404, "{name}");
    }
    let (failed, problem) = tool(
        &fakes,
        "create_expense",
        json!({
            "groupId": closed["id"],
            "title": "Pizza",
            "spentOn": "2026-12-12",
            "amount": "10",
            "currency": "EUR",
            "payers": [{ "memberId": closed["me"], "amount": "10" }],
            "split": "equal",
            "shares": [{ "memberId": closed["me"] }],
        }),
    )
    .await;
    assert!(failed);
    assert_eq!(problem["status"], 404);

    // The app still sees it.
    let response = fakes
        .send(
            Request::get(format!("/api/v1/groups/{}", closed["id"].as_str().unwrap()))
                .header(header::AUTHORIZATION, "Bearer good")
                .body(Body::empty())
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::OK);
}

#[tokio::test]
async fn an_ai_app_waits_until_the_user_approves_it() {
    let fakes = Fakes::new();
    create_group(&fakes, json!({ "name": "Trip", "baseCurrency": "EUR" })).await;

    // It connects and sees the tools, but gets nothing until approved.
    let body = call(&fakes, "new-agent", "tools/list", json!({})).await;
    assert!(body["result"]["tools"].is_array());
    let (failed, problem) = tool_as(&fakes, "new-agent", "list_groups", json!({})).await;
    assert!(failed);
    assert_eq!(problem["code"], "agent_app_pending");
    let detail = problem["detail"].as_str().unwrap();
    assert!(
        detail.contains("Helpful Assistant (assistant.example)"),
        "{detail}"
    );

    let response = fakes.send(settings(Method::GET, "", None)).await;
    assert_eq!(response.status(), StatusCode::OK);
    let ai = json_body(response).await;
    assert_eq!(ai["access"], "add");
    let app = ai["apps"]
        .as_array()
        .unwrap()
        .iter()
        .find(|app| app["status"] == "pending")
        .unwrap()
        .clone();
    assert_eq!(app["name"], "Helpful Assistant");
    assert_eq!(app["origin"], "assistant.example");
    let id = app["id"].as_str().unwrap();

    let response = fakes
        .send(settings(Method::POST, &format!("/apps/{id}/approve"), None))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    let (failed, groups) = tool_as(&fakes, "new-agent", "list_groups", json!({})).await;
    assert!(!failed, "{groups}");
    assert_eq!(groups[0]["name"], "Trip");

    let response = fakes
        .send(settings(Method::POST, &format!("/apps/{id}/reject"), None))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    let (failed, problem) = tool_as(&fakes, "new-agent", "list_groups", json!({})).await;
    assert!(failed);
    assert_eq!(problem["code"], "agent_app_rejected");

    // Removed, it is asked about again.
    let response = fakes
        .send(settings(Method::DELETE, &format!("/apps/{id}"), None))
        .await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    let (_, problem) = tool_as(&fakes, "new-agent", "list_groups", json!({})).await;
    assert_eq!(problem["code"], "agent_app_pending");
}

#[tokio::test]
async fn limits_the_apps_and_keys_of_a_user() {
    // Alice has approved one app already; one more key fills her limit.
    let fakes = Fakes::new();
    let response = fakes.send(settings(Method::GET, "", None)).await;
    assert_eq!(json_body(response).await["maxClients"], 3);
    let key = || settings(Method::POST, "/keys", Some(json!({ "name": "Ollama" })));
    assert_eq!(fakes.send(key()).await.status(), StatusCode::CREATED);

    tool_as(&fakes, "new-agent", "list_groups", json!({})).await;
    let response = fakes.send(settings(Method::GET, "", None)).await;
    let ai = json_body(response).await;
    let pending = ai["apps"]
        .as_array()
        .unwrap()
        .iter()
        .find(|app| app["status"] == "pending")
        .unwrap();
    let id = pending["id"].as_str().unwrap();
    assert_eq!(
        fakes
            .send(settings(Method::POST, &format!("/apps/{id}/approve"), None))
            .await
            .status(),
        StatusCode::OK
    );

    let response = fakes.send(key()).await;
    assert_eq!(response.status(), StatusCode::CONFLICT);
    assert_eq!(json_body(response).await["code"], "too_many_ai_clients");
}

#[tokio::test]
async fn agents_cannot_change_their_own_settings() {
    let fakes = Fakes::new();
    let response = fakes
        .send(
            Request::get("/api/v1/me/ai")
                .header(header::AUTHORIZATION, "Bearer agent")
                .body(Body::empty())
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn keeps_agents_within_the_users_and_the_groups_level() {
    let fakes = Fakes::new();
    let trip = create_group(&fakes, json!({ "name": "Trip", "baseCurrency": "EUR" })).await;
    let flat = create_group(
        &fakes,
        json!({ "name": "Flat", "baseCurrency": "EUR", "aiAccess": "add" }),
    )
    .await;

    // The user lets agents change everything; the group's owners let
    // them add, not change.
    let response = fakes
        .send(settings(
            Method::PATCH,
            "",
            Some(json!({ "access": "editAll" })),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    let (failed, added) = tool(&fakes, "create_expense", expense(&flat, "10")).await;
    assert!(!failed, "{added}");
    let mut change = expense(&flat, "12");
    change["expenseId"] = added["id"].clone();
    change["version"] = added["version"].clone();
    let (failed, problem) = tool(&fakes, "update_expense", change).await;
    assert!(failed);
    assert_eq!(problem["code"], "agent_access_refused");

    // The user lets them only read, wherever.
    let response = fakes
        .send(settings(
            Method::PATCH,
            "",
            Some(json!({ "access": "read" })),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await["access"], "read");
    let (failed, problem) = tool(&fakes, "create_expense", expense(&trip, "10")).await;
    assert!(failed);
    assert_eq!(problem["code"], "agent_access_refused");
    let (failed, _) = tool(&fakes, "get_balances", json!({ "groupId": trip["id"] })).await;
    assert!(!failed);

    // Or nothing at all.
    let response = fakes
        .send(settings(
            Method::PATCH,
            "",
            Some(json!({ "access": "none" })),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    let (failed, groups) = tool(&fakes, "list_groups", json!({})).await;
    assert!(!failed);
    assert_eq!(groups, json!([]));
    let (failed, problem) = tool(&fakes, "get_balances", json!({ "groupId": trip["id"] })).await;
    assert!(failed);
    assert_eq!(problem["status"], 404);
}

#[tokio::test]
async fn limits_how_often_agents_write() {
    let fakes = Fakes::new();
    let trip = create_group(&fakes, json!({ "name": "Trip", "baseCurrency": "EUR" })).await;
    for _ in 0..30 {
        let (failed, result) = tool(&fakes, "create_expense", expense(&trip, "1")).await;
        assert!(!failed, "{result}");
    }
    let (failed, problem) = tool(&fakes, "create_expense", expense(&trip, "1")).await;
    assert!(failed);
    assert_eq!(problem["code"], "rate_limited");
    // Reading goes on.
    let (failed, _) = tool(&fakes, "list_groups", json!({})).await;
    assert!(!failed);
}

#[tokio::test]
async fn takes_agent_keys_the_user_created() {
    let fakes = Fakes::new();
    let trip = create_group(&fakes, json!({ "name": "Trip", "baseCurrency": "EUR" })).await;
    let response = fakes
        .send(settings(
            Method::POST,
            "/keys",
            Some(json!({ "name": "Ollama", "days": 30 })),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let created = json_body(response).await;
    let token = created["token"].as_str().unwrap().to_owned();
    assert!(token.starts_with("schplitt_agent_"));
    assert_eq!(created["key"]["name"], "Ollama");

    let (failed, groups) = tool_as(&fakes, &token, "list_groups", json!({})).await;
    assert!(!failed, "{groups}");
    assert_eq!(groups[0]["name"], "Trip");
    let (failed, expense) =
        tool_as(&fakes, &token, "create_expense", expense(&trip, "12.50")).await;
    assert!(!failed, "{expense}");
    assert_eq!(
        *fakes.groups.agents.lock().unwrap(),
        vec![Some(ActingAgent::Key)]
    );

    // Not for the REST API.
    let response = fakes
        .send(
            Request::get("/api/v1/groups")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);

    let id = created["key"]["id"].as_str().unwrap();
    let response = fakes
        .send(settings(Method::DELETE, &format!("/keys/{id}"), None))
        .await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    let ping = json!({ "jsonrpc": "2.0", "id": 1, "method": "tools/list" });
    let response = fakes.send(rpc(Some(&token), &ping)).await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    assert!(challenge(&response).contains(r#"error="invalid_token""#));

    let response = fakes
        .send(settings(
            Method::POST,
            "/keys",
            Some(json!({ "name": "Forever", "days": 1000 })),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(json_body(response).await["code"], "invalid_key_lifetime");
}
