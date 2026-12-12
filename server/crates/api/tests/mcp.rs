//! HTTP behaviour of the MCP endpoint for AI agents (ADR 0012), with
//! groups in memory. The fake agent verifier signs "Bearer agent" in as
//! Alice; the app's token "good" does not count there.

mod support;

use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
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
    let body = call(
        fakes,
        "agent",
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
    let response = fakes
        .send(
            Request::post("/api/v1/groups")
                .header(header::AUTHORIZATION, "Bearer good")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({ "name": "Trip", "baseCurrency": "EUR" }).to_string(),
                ))
                .unwrap(),
        )
        .await;
    let trip = json_body(response).await;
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
    let (failed, problem) = tool(
        &fakes,
        "create_payment",
        json!({
            "groupId": "00000000-0000-0000-0000-000000000000",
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
    let create = |name: &str, allowed: bool| {
        Request::post("/api/v1/groups")
            .header(header::AUTHORIZATION, "Bearer good")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({ "name": name, "baseCurrency": "EUR", "aiAgentsAllowed": allowed })
                    .to_string(),
            ))
            .unwrap()
    };
    let open = json_body(fakes.send(create("Trip", true)).await).await;
    let closed = json_body(fakes.send(create("Family", false)).await).await;
    assert_eq!(open["aiAgentsAllowed"], true);
    assert_eq!(closed["aiAgentsAllowed"], false);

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
