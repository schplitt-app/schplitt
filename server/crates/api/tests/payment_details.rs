//! Payment details (ADR 0011): saved through `PATCH /api/v1/me`, read by
//! co-members through `GET …/members/{memberId}/payment-details`.

mod support;

use application::ports::NewGroup;
use application::testing::user;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{Currency, GroupId, GroupPermissions, Member, Name, Role};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};

async fn send(
    fakes: &Fakes,
    token: &str,
    method: Method,
    path: &str,
    body: Option<Value>,
) -> Response<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(path)
        .header(header::AUTHORIZATION, format!("Bearer {token}"));
    let request = match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string())),
        None => builder.body(Body::empty()),
    };
    fakes.send(request.unwrap()).await
}

/// Bob's group with Alice as a member and the placeholder Carol.
fn bobs_flat(fakes: &Fakes) -> (GroupId, Member, Member, Member) {
    let created = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Flat").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &user(2, "Bob"),
    );
    let id = created.group.id;
    let alice = fakes.groups.add_user(id, &user(1, "Alice"), Role::Member);
    let carol = fakes.groups.add_placeholder_now(id, "Carol");
    (id, created.members[0].clone(), alice, carol)
}

fn details_path(group: GroupId, member: &Member) -> String {
    format!(
        "/api/v1/groups/{group}/members/{}/payment-details",
        member.id
    )
}

#[tokio::test]
async fn users_save_their_details_and_co_members_read_them() {
    let fakes = Fakes::new();
    let (flat, bob, _, _) = bobs_flat(&fakes);
    let saved = send(
        &fakes,
        "bob",
        Method::PATCH,
        "/api/v1/me",
        Some(json!({ "paymentDetails": {
            "paypalMe": "https://www.paypal.me/BobB/10EUR",
            "iban": "de89 3704 0044 0532 0130 00",
            "accountHolder": " Bob Builder ",
            "wero": "0049 170 1234567",
        }})),
    )
    .await;
    assert_eq!(saved.status(), StatusCode::OK);
    let expected = json!({
        "paypalMe": "BobB",
        "paypalMeLink": "https://paypal.me/BobB",
        "iban": "DE89370400440532013000",
        "accountHolder": "Bob Builder",
        "wero": "+491701234567",
    });
    assert_eq!(json_body(saved).await["paymentDetails"], expected);

    let me = send(&fakes, "bob", Method::GET, "/api/v1/me", None).await;
    assert_eq!(json_body(me).await["paymentDetails"], expected);

    let read = send(&fakes, "good", Method::GET, &details_path(flat, &bob), None).await;
    assert_eq!(read.status(), StatusCode::OK);
    assert_eq!(header_of(&read, header::CACHE_CONTROL), "no-store");
    assert_eq!(json_body(read).await, expected);
}

#[tokio::test]
async fn saving_replaces_and_clearing_deletes() {
    let fakes = Fakes::new();
    let (flat, _, alice, _) = bobs_flat(&fakes);
    for body in [
        json!({ "paymentDetails": { "paypalMe": "AliceA1", "wero": "alice@example.org" } }),
        json!({ "paymentDetails": { "wero": "alice@example.org" } }),
    ] {
        let response = send(&fakes, "good", Method::PATCH, "/api/v1/me", Some(body)).await;
        assert_eq!(response.status(), StatusCode::OK);
    }
    let read = send(
        &fakes,
        "bob",
        Method::GET,
        &details_path(flat, &alice),
        None,
    )
    .await;
    assert_eq!(json_body(read).await["paypalMe"], Value::Null);

    // A profile change without payment details keeps them.
    let renamed = send(
        &fakes,
        "good",
        Method::PATCH,
        "/api/v1/me",
        Some(json!({ "displayName": "Ali" })),
    )
    .await;
    assert_eq!(
        json_body(renamed).await["paymentDetails"]["wero"],
        "alice@example.org"
    );

    let cleared = send(
        &fakes,
        "good",
        Method::PATCH,
        "/api/v1/me",
        Some(json!({ "paymentDetails": { "wero": "  ", "iban": null } })),
    )
    .await;
    assert_eq!(cleared.status(), StatusCode::OK);
    let read = send(
        &fakes,
        "bob",
        Method::GET,
        &details_path(flat, &alice),
        None,
    )
    .await;
    assert_eq!(read.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn refuses_invalid_details() {
    let fakes = Fakes::new();
    for (details, code) in [
        (
            json!({ "paypalMe": "https://evil.example/BobB" }),
            "invalid_paypal_me",
        ),
        (json!({ "iban": "DE88370400440532013000" }), "invalid_iban"),
        (
            json!({ "iban": "DE89370400440532013000", "accountHolder": "x".repeat(71) }),
            "invalid_account_holder",
        ),
        (json!({ "wero": "0170 1234567" }), "invalid_wero"),
        (json!({ "accountHolder": "Bob" }), "holder_without_iban"),
    ] {
        let response = send(
            &fakes,
            "bob",
            Method::PATCH,
            "/api/v1/me",
            Some(json!({ "paymentDetails": details })),
        )
        .await;
        assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
        assert_eq!(json_body(response).await["code"], code);
    }
}

#[tokio::test]
async fn only_current_members_learn_anything() {
    let fakes = Fakes::new();
    let (flat, bob, alice, carol) = bobs_flat(&fakes);
    let response = send(
        &fakes,
        "good",
        Method::PATCH,
        "/api/v1/me",
        Some(json!({ "paymentDetails": { "paypalMe": "AliceA1" } })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);

    for (token, member) in [
        // Not a member, a placeholder, a member who saved nothing.
        ("admin", &alice),
        ("bob", &carol),
        ("good", &bob),
    ] {
        let response = send(
            &fakes,
            token,
            Method::GET,
            &details_path(flat, member),
            None,
        )
        .await;
        assert_eq!(response.status(), StatusCode::NOT_FOUND, "{token}");
    }

    // Once Alice leaves, Bob no longer sees her details.
    let left = send(
        &fakes,
        "good",
        Method::DELETE,
        &format!(
            "/api/v1/groups/{flat}/members/{}?version={}",
            alice.id, alice.version
        ),
        None,
    )
    .await;
    assert_eq!(left.status(), StatusCode::NO_CONTENT);
    let response = send(
        &fakes,
        "bob",
        Method::GET,
        &details_path(flat, &alice),
        None,
    )
    .await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}
