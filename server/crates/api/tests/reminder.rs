//! HTTP behaviour of payment reminders, with everything in memory. The
//! fake verifier signs every request with "Bearer good" in as Alice.

mod support;

use application::ports::NewGroup;
use application::testing::user;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use chrono::TimeDelta;
use domain::{Currency, GroupId, GroupPermissions, Member, Name, Role};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};

async fn send(fakes: &Fakes, method: Method, path: &str, body: Option<Value>) -> Response<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(path)
        .header(header::AUTHORIZATION, "Bearer good");
    let request = match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    };
    fakes.send(request).await
}

/// Alice's group with Bob, who has an account, and Carol, a placeholder.
struct Trip {
    id: GroupId,
    alice: Member,
    bob: Member,
    carol: Member,
}

impl Trip {
    fn reminders(&self) -> String {
        format!("/api/v1/groups/{}/reminders", self.id)
    }
}

fn trip(fakes: &Fakes) -> Trip {
    let created = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Trip").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &user(1, "Alice"),
    );
    let id = created.group.id;
    let bob = fakes.groups.add_user(id, &user(2, "Bob"), Role::Member);
    let carol = fakes.groups.add_placeholder_now(id, "Carol");
    Trip {
        id,
        alice: created.members[0].clone(),
        bob,
        carol,
    }
}

/// Alice paid 90 € for all three: Bob and Carol owe her 30 € each.
async fn after_dinner(fakes: &Fakes) -> Trip {
    let trip = trip(fakes);
    let response = send(
        fakes,
        Method::POST,
        &format!("/api/v1/groups/{}/expenses", trip.id),
        Some(json!({
            "title": "Dinner",
            "spentOn": "2026-11-01",
            "amount": 9000,
            "currency": "EUR",
            "payers": [{ "memberId": trip.alice.id.as_uuid(), "amount": 9000 }],
            "splitMethod": "equal",
            "shares": [
                { "memberId": trip.alice.id.as_uuid() },
                { "memberId": trip.bob.id.as_uuid() },
                { "memberId": trip.carol.id.as_uuid() },
            ],
        })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    trip
}

async fn problem(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    json_body(response).await["code"].clone()
}

#[tokio::test]
async fn reminds_a_debtor_once_a_day() {
    let fakes = Fakes::new();
    let trip = after_dinner(&fakes).await;
    let bob = json!({ "memberId": trip.bob.id.as_uuid() });

    let response = send(&fakes, Method::POST, &trip.reminders(), Some(bob.clone())).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let sent = json_body(response).await;
    assert_eq!(sent["reminders"].as_array().unwrap().len(), 1);
    assert_eq!(
        sent["reminders"][0]["memberId"],
        json!(trip.bob.id.as_uuid())
    );
    assert!(sent["reminders"][0]["sentAt"].is_string());

    let response = send(&fakes, Method::GET, &trip.reminders(), None).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await, sent);

    fakes.groups.advance_clock(TimeDelta::hours(23));
    let response = send(&fakes, Method::POST, &trip.reminders(), Some(json!({}))).await;
    assert_eq!(header_of(&response, header::RETRY_AFTER), "3600");
    assert_eq!(
        problem(response, StatusCode::TOO_MANY_REQUESTS).await,
        "reminded_recently"
    );

    fakes.groups.advance_clock(TimeDelta::hours(1));
    let response = send(&fakes, Method::POST, &trip.reminders(), Some(bob)).await;
    assert_eq!(response.status(), StatusCode::CREATED);
}

#[tokio::test]
async fn placeholders_and_settled_groups_get_no_reminders() {
    let fakes = Fakes::new();
    let trip = trip(&fakes);
    let response = send(&fakes, Method::POST, &trip.reminders(), Some(json!({}))).await;
    assert_eq!(
        problem(response, StatusCode::CONFLICT).await,
        "nothing_owed"
    );
    let carol = json!({ "memberId": trip.carol.id.as_uuid() });
    let response = send(&fakes, Method::POST, &trip.reminders(), Some(carol)).await;
    assert_eq!(
        problem(response, StatusCode::CONFLICT).await,
        "not_remindable"
    );
    let response = send(
        &fakes,
        Method::POST,
        &trip.reminders(),
        Some(json!({ "member": trip.bob.id.as_uuid() })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
}

#[tokio::test]
async fn strangers_cannot_remind_anyone() {
    let fakes = Fakes::new();
    let others = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Others").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &user(2, "Bob"),
    );
    let path = format!("/api/v1/groups/{}/reminders", others.group.id);
    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
    let response = send(&fakes, Method::POST, &path, Some(json!({}))).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}
