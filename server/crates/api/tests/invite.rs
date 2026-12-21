//! HTTP behaviour of the invite routes, with groups and invites in memory.
//! The fake verifier signs every request with "Bearer good" in as Alice.

mod support;

use application::ports::NewGroup;
use application::testing::user;
use application::use_cases::Limits;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{
    Currency, GroupId, GroupPermissions, InviteLifetime, Member, MemberId, Name, NewInvite, Role,
};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};

fn request(method: Method, path: &str, body: Option<Value>, signed_in: bool) -> Request<Body> {
    let mut builder = Request::builder().method(method).uri(path);
    if signed_in {
        builder = builder.header(header::AUTHORIZATION, "Bearer good");
    }
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

async fn send(fakes: &Fakes, method: Method, path: &str, body: Option<Value>) -> Response<Body> {
    fakes.send(request(method, path, body, true)).await
}

/// Asserts a problem response and returns its body.
async fn problem(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    json_body(response).await
}

/// Alice's group "Trip" with the placeholder Carol; returns the group's
/// path, Alice's member and Carol.
async fn alices_trip(fakes: &Fakes) -> (String, Value, Value) {
    let response = send(
        fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Trip", "baseCurrency": "EUR" })),
    )
    .await;
    let trip = json_body(response).await;
    let path = format!("/api/v1/groups/{}", trip["id"].as_str().unwrap());
    let carol = send(
        fakes,
        Method::POST,
        &format!("{path}/members"),
        Some(json!({ "displayName": "Carol" })),
    )
    .await;
    let carol = json_body(carol).await;
    (path, trip["members"][0].clone(), carol)
}

/// Bob's group "Flat", in which Alice is not a member yet.
fn bobs_flat(fakes: &Fakes, permissions: GroupPermissions) -> (GroupId, Member) {
    let created = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Flat").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions,
            categories: Vec::new(),
        },
        &user(2, "Bob"),
    );
    let dave = fakes.groups.add_placeholder_now(created.group.id, "Dave");
    (created.group.id, dave)
}

/// A token for Bob's group, created by Bob.
fn bobs_invite(fakes: &Fakes, group: GroupId, placeholder: Option<MemberId>) -> String {
    let lifetime = InviteLifetime::default();
    let invite = match placeholder {
        Some(placeholder) => NewInvite::for_placeholder(lifetime, placeholder),
        None => NewInvite::for_anyone(lifetime, None),
    };
    let created = fakes.groups.invite_now(group, &invite, &user(2, "Bob"));
    created.token.as_str().to_owned()
}

async fn preview(fakes: &Fakes, token: &str, client: &str) -> Response<Body> {
    let mut request = request(
        Method::POST,
        "/api/v1/invites/preview",
        Some(json!({ "token": token })),
        false,
    );
    request
        .headers_mut()
        .insert("x-forwarded-for", client.parse().unwrap());
    fakes.send(request).await
}

async fn accept(fakes: &Fakes, token: &str) -> Response<Body> {
    send(
        fakes,
        Method::POST,
        "/api/v1/invites/accept",
        Some(json!({ "token": token })),
    )
    .await
}

#[tokio::test]
async fn creates_lists_and_revokes_invites() {
    let fakes = Fakes::new();
    let (trip, alice, _) = alices_trip(&fakes).await;
    let invites = format!("{trip}/invites");

    let response = send(&fakes, Method::POST, &invites, Some(json!({}))).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let created = json_body(response).await;
    let token = created["token"].as_str().unwrap();
    assert_ne!(token, "");
    let invite = &created["invite"];
    assert_eq!(invite["createdBy"], alice["id"]);
    assert_eq!(invite["placeholderId"], Value::Null);
    assert_eq!(invite["maxUses"], Value::Null);
    assert_eq!(invite["uses"], 0);
    assert_eq!(invite["createdAt"], "2026-11-01T12:00:00Z");
    assert_eq!(invite["expiresAt"], "2026-11-08T12:00:00Z");

    let response = send(&fakes, Method::GET, &invites, None).await;
    assert_eq!(response.status(), StatusCode::OK);
    let listed = json_body(response).await;
    assert_eq!(listed, json!([invite]));
    assert!(
        !listed.to_string().contains(token),
        "the list shows no token"
    );

    let one = format!("{invites}/{}", invite["id"].as_str().unwrap());
    let response = send(&fakes, Method::DELETE, &one, None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    let listed = json_body(send(&fakes, Method::GET, &invites, None).await).await;
    assert_eq!(listed, json!([]));
    let again = send(&fakes, Method::DELETE, &one, None).await;
    problem(again, StatusCode::NOT_FOUND).await;
}

#[tokio::test]
async fn creates_personal_invites_with_limits() {
    let fakes = Fakes::new();
    let (trip, _, carol) = alices_trip(&fakes).await;
    let response = send(
        &fakes,
        Method::POST,
        &format!("{trip}/invites"),
        Some(json!({ "placeholderId": carol["id"], "expiresInHours": 1, "maxUses": 1 })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let invite = &json_body(response).await["invite"];
    assert_eq!(invite["placeholderId"], carol["id"]);
    assert_eq!(invite["maxUses"], 1);
    assert_eq!(invite["expiresAt"], "2026-11-01T13:00:00Z");
}

#[tokio::test]
async fn rejects_invalid_invites() {
    let fakes = Fakes::new();
    let (trip, alice, carol) = alices_trip(&fakes).await;
    for (body, code) in [
        (json!({ "expiresInHours": 0 }), "invalid_lifetime"),
        (json!({ "expiresInHours": 721 }), "invalid_lifetime"),
        (json!({ "maxUses": 0 }), "invalid_max_uses"),
        (json!({ "maxUses": 1001 }), "invalid_max_uses"),
        (
            json!({ "placeholderId": carol["id"], "maxUses": 2 }),
            "invalid_max_uses",
        ),
        (json!({ "placeholderId": alice["id"] }), "not_a_placeholder"),
    ] {
        let response = send(
            &fakes,
            Method::POST,
            &format!("{trip}/invites"),
            Some(body.clone()),
        )
        .await;
        let problem = problem(response, StatusCode::UNPROCESSABLE_ENTITY).await;
        assert_eq!(problem["code"], code, "{body}");
    }
}

#[tokio::test]
async fn members_invite_only_if_the_group_allows_it() {
    let fakes = Fakes::new();
    let (group, _) = bobs_flat(
        &fakes,
        GroupPermissions {
            members_can_invite: false,
            ..GroupPermissions::default()
        },
    );
    fakes
        .groups
        .add_user(group, &user(1, "Alice"), Role::Member);
    let invites = format!("/api/v1/groups/{group}/invites");
    for (method, body) in [(Method::POST, Some(json!({}))), (Method::GET, None)] {
        let response = send(&fakes, method.clone(), &invites, body).await;
        let body = problem(response, StatusCode::FORBIDDEN).await;
        assert_eq!(body["code"], "forbidden", "{method}");
    }
}

#[tokio::test]
async fn strangers_do_not_find_the_invites() {
    let fakes = Fakes::new();
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let response = send(
        &fakes,
        Method::GET,
        &format!("/api/v1/groups/{group}/invites"),
        None,
    )
    .await;
    problem(response, StatusCode::NOT_FOUND).await;
}

#[tokio::test]
async fn anyone_with_the_link_sees_the_preview() {
    let fakes = Fakes::new();
    let (group, dave) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, Some(dave.id));

    let response = preview(&fakes, &token, "192.0.2.1").await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({
            "groupName": "Flat",
            "memberCount": 2,
            "invitedBy": "Bob",
            "placeholderName": "Dave",
            "expiresAt": "2026-11-08T12:00:00Z",
        })
    );
}

#[tokio::test]
async fn unknown_tokens_are_invalid_invites() {
    let fakes = Fakes::new();
    for token in ["unknown".to_owned(), String::new(), "x".repeat(129)] {
        let response = preview(&fakes, &token, "192.0.2.1").await;
        let body = problem(response, StatusCode::NOT_FOUND).await;
        assert_eq!(body["code"], "invalid_invite");
        let response = accept(&fakes, &token).await;
        let body = problem(response, StatusCode::NOT_FOUND).await;
        assert_eq!(body["code"], "invalid_invite");
    }
}

#[tokio::test]
async fn accepting_joins_the_group_once() {
    let fakes = Fakes::new();
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, None);

    let response = accept(&fakes, &token).await;
    assert_eq!(response.status(), StatusCode::OK);
    let joined = json_body(response).await;
    assert_eq!(joined["groupId"], group.to_string());
    assert_eq!(joined["joined"], true);

    let response = send(
        &fakes,
        Method::GET,
        &format!("/api/v1/groups/{group}"),
        None,
    )
    .await;
    assert_eq!(json_body(response).await["me"], joined["memberId"]);

    let again = json_body(accept(&fakes, &token).await).await;
    assert_eq!(again["memberId"], joined["memberId"]);
    assert_eq!(again["joined"], false);
}

#[tokio::test]
async fn members_cannot_take_over_a_placeholder() {
    let fakes = Fakes::new();
    let (group, dave) = bobs_flat(&fakes, GroupPermissions::default());
    fakes
        .groups
        .add_user(group, &user(1, "Alice"), Role::Member);
    let token = bobs_invite(&fakes, group, Some(dave.id));
    let body = problem(accept(&fakes, &token).await, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "already_member");
}

#[tokio::test]
async fn accepting_needs_a_signed_in_user() {
    let fakes = Fakes::new();
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, None);
    let response = fakes
        .send(request(
            Method::POST,
            "/api/v1/invites/accept",
            Some(json!({ "token": token })),
            false,
        ))
        .await;
    problem(response, StatusCode::UNAUTHORIZED).await;
}

#[tokio::test]
async fn limits_requests_per_client() {
    let fakes = Fakes::new();
    for _ in 0..20 {
        let response = preview(&fakes, "unknown", "192.0.2.1").await;
        assert_eq!(response.status(), StatusCode::NOT_FOUND);
    }
    let response = preview(&fakes, "unknown", "192.0.2.1").await;
    let retry_after: u64 = header_of(&response, header::RETRY_AFTER).parse().unwrap();
    assert!((1..=3).contains(&retry_after), "{retry_after}");
    let body = problem(response, StatusCode::TOO_MANY_REQUESTS).await;
    assert_eq!(body["code"], "rate_limited");

    // Another client still gets through.
    let response = preview(&fakes, "unknown", "192.0.2.2").await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn a_group_has_at_most_50_open_invites() {
    let fakes = Fakes::new();
    let (trip, _, _) = alices_trip(&fakes).await;
    let invites = format!("{trip}/invites");
    for _ in 0..50 {
        let response = send(&fakes, Method::POST, &invites, Some(json!({}))).await;
        assert_eq!(response.status(), StatusCode::CREATED);
    }
    let response = send(&fakes, Method::POST, &invites, Some(json!({}))).await;
    let body = problem(response, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "too_many_invites");
}

#[tokio::test]
async fn a_group_has_at_most_500_members() {
    let fakes = Fakes::new();
    let (trip, _, _) = alices_trip(&fakes).await;
    let members = format!("{trip}/members");
    // Alice and Carol are members already.
    for number in 2..500 {
        let response = send(
            &fakes,
            Method::POST,
            &members,
            Some(json!({ "displayName": format!("Guest {number}") })),
        )
        .await;
        assert_eq!(response.status(), StatusCode::CREATED);
    }
    let response = send(
        &fakes,
        Method::POST,
        &members,
        Some(json!({ "displayName": "One too many" })),
    )
    .await;
    let body = problem(response, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "group_full");
}

#[tokio::test]
async fn nobody_joins_a_full_group() {
    let fakes = Fakes::new();
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, None);
    // Bob and Dave are members already; placeholders fill the rest.
    for number in 2..500 {
        fakes
            .groups
            .add_placeholder_now(group, &format!("Guest {number}"));
    }
    let body = problem(accept(&fakes, &token).await, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "group_full");
}

#[tokio::test]
async fn the_server_limits_members_with_an_account() {
    // Bob has an account, Dave is a placeholder.
    let fakes = Fakes::with_limits(Limits {
        members_with_account: 1,
        ..Limits::default()
    });
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, None);
    let body = problem(accept(&fakes, &token).await, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "group_full");

    // People without an account do not count.
    let fakes = Fakes::with_limits(Limits {
        members_with_account: 2,
        ..Limits::default()
    });
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, None);
    for number in 0..10 {
        fakes
            .groups
            .add_placeholder_now(group, &format!("Guest {number}"));
    }
    assert_eq!(accept(&fakes, &token).await.status(), StatusCode::OK);
}

#[tokio::test]
async fn nobody_joins_beyond_the_servers_limit_of_groups() {
    let fakes = Fakes::with_limits(Limits {
        groups_per_user: Some(1),
        ..Limits::default()
    });
    // Alice, who accepts, is in a group of her own already.
    alices_trip(&fakes).await;
    let (group, _) = bobs_flat(&fakes, GroupPermissions::default());
    let token = bobs_invite(&fakes, group, None);
    let body = problem(accept(&fakes, &token).await, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "too_many_groups");
}
