//! HTTP behaviour of the group and member routes, with groups in memory.
//! The fake verifier signs every request with "Bearer good" in as Alice.

mod support;

use std::sync::atomic::Ordering;

use application::ports::NewGroup;
use application::testing::user;
use application::use_cases::Limits;
use axum::body::{Body, to_bytes};
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{Currency, GroupId, GroupPermissions, Name, Role};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};

fn request(method: Method, path: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(path)
        .header(header::AUTHORIZATION, "Bearer good");
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

async fn send(fakes: &Fakes, method: Method, path: &str, body: Option<Value>) -> Response<Body> {
    fakes.send(request(method, path, body)).await
}

/// Asserts a problem response and returns its body.
async fn problem(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    let body = json_body(response).await;
    assert_eq!(body["status"], status.as_u16());
    body
}

/// Alice creates "Trip" and gets its JSON back.
async fn create_trip(fakes: &Fakes) -> Value {
    let response = send(
        fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": " Trip ", "baseCurrency": "EUR" })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    json_body(response).await
}

fn group_path(group: &Value) -> String {
    format!("/api/v1/groups/{}", group["id"].as_str().unwrap())
}

#[tokio::test]
async fn creating_a_group_makes_the_user_its_owner() {
    let fakes = Fakes::new();
    let response = send(
        &fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Trip", "baseCurrency": "EUR" })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    assert_eq!(
        header_of(&response, header::LOCATION),
        "/api/v1/groups/00000000-0000-0000-0000-000000001001"
    );
    assert_eq!(
        json_body(response).await,
        json!({
            "id": "00000000-0000-0000-0000-000000001001",
            "name": "Trip",
            "baseCurrency": "EUR",
            "permissions": {
                "membersCanInvite": true,
                "membersCanManageMembers": true,
                "membersCanEditAllEntries": true,
            },
            "aiAccess": "add",
            "categoryIcons": true,
            "version": 1,
            "me": "00000000-0000-0000-0000-000000001002",
            "members": [{
                "id": "00000000-0000-0000-0000-000000001002",
                "displayName": "Alice",
                "role": "owner",
                "placeholder": false,
                "removed": false,
                "version": 1,
            }],
        })
    );
}

#[tokio::test]
async fn refuses_groups_beyond_the_servers_limit() {
    let fakes = Fakes::with_limits(Limits {
        groups_per_user: Some(1),
        ..Limits::default()
    });
    create_trip(&fakes).await;
    let response = send(
        &fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Ski", "baseCurrency": "CHF" })),
    )
    .await;
    let body = problem(response, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "too_many_groups");
}

#[tokio::test]
async fn a_group_made_on_a_device_keeps_its_ids() {
    let fakes = Fakes::new();
    let group = "0190a000-0000-7000-8000-000000000100";
    let member = "0190a000-0000-7000-8000-000000000001";
    let body = json!({
        "id": group,
        "memberId": member,
        "name": "Trip",
        "baseCurrency": "EUR",
    });
    let response = send(&fakes, Method::POST, "/api/v1/groups", Some(body.clone())).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let created = json_body(response).await;
    assert_eq!(created["id"], group);
    assert_eq!(created["me"], member);
    assert_eq!(created["members"][0]["id"], member);

    // Sent again, say after the answer was lost.
    let again = send(&fakes, Method::POST, "/api/v1/groups", Some(body)).await;
    let body = problem(again, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "id_taken");

    // A new group may not take an existing member's ID either.
    let response = send(
        &fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({
            "id": "0190a000-0000-7000-8000-000000000101",
            "memberId": member,
            "name": "Flat",
            "baseCurrency": "EUR",
        })),
    )
    .await;
    let body = problem(response, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "id_taken");

    // Chosen IDs are UUIDv7s, as everywhere else.
    let response = send(
        &fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({
            "id": "00000000-0000-0000-0000-000000000000",
            "name": "Attic",
            "baseCurrency": "EUR",
        })),
    )
    .await;
    let body = problem(response, StatusCode::UNPROCESSABLE_ENTITY).await;
    assert_eq!(body["code"], "invalid_id");
}

#[tokio::test]
async fn lists_and_reads_the_users_groups() {
    let fakes = Fakes::new();
    let trip = create_trip(&fakes).await;
    let response = send(&fakes, Method::GET, "/api/v1/groups", None).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!([{
            "id": trip["id"],
            "name": "Trip",
            "baseCurrency": "EUR",
            "role": "owner",
            "balance": 0,
            "version": 1,
        }])
    );

    let response = send(&fakes, Method::GET, &group_path(&trip), None).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await, trip);
}

#[tokio::test]
async fn unknown_groups_and_malformed_ids_are_not_found() {
    let fakes = Fakes::new();
    for path in [
        "/api/v1/groups/00000000-0000-0000-0000-000000000042",
        "/api/v1/groups/not-a-uuid",
    ] {
        let response = send(&fakes, Method::GET, path, None).await;
        problem(response, StatusCode::NOT_FOUND).await;
    }
}

#[tokio::test]
async fn groups_need_a_signed_in_user() {
    let response = Fakes::new()
        .send(Request::get("/api/v1/groups").body(Body::empty()).unwrap())
        .await;
    problem(response, StatusCode::UNAUTHORIZED).await;
}

#[tokio::test]
async fn rejects_invalid_names_and_currencies() {
    let fakes = Fakes::new();
    for (body, code) in [
        (
            json!({ "name": " ", "baseCurrency": "EUR" }),
            "invalid_name",
        ),
        (
            json!({ "name": "Bob\u{202E}", "baseCurrency": "EUR" }),
            "invalid_name",
        ),
        (
            json!({ "name": "Trip", "baseCurrency": "eur" }),
            "unknown_currency",
        ),
        (
            json!({ "name": "Trip", "baseCurrency": "XYZ" }),
            "unknown_currency",
        ),
    ] {
        let response = send(&fakes, Method::POST, "/api/v1/groups", Some(body)).await;
        let body = problem(response, StatusCode::UNPROCESSABLE_ENTITY).await;
        assert_eq!(body["code"], code);
    }
}

#[tokio::test]
async fn malformed_bodies_get_problem_details() {
    let fakes = Fakes::new();
    let not_json = Request::post("/api/v1/groups")
        .header(header::AUTHORIZATION, "Bearer good")
        .header(header::CONTENT_TYPE, "application/json")
        .body(Body::from("{"))
        .unwrap();
    problem(fakes.send(not_json).await, StatusCode::BAD_REQUEST).await;

    let no_content_type = Request::post("/api/v1/groups")
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::from(r#"{"name":"Trip","baseCurrency":"EUR"}"#))
        .unwrap();
    problem(
        fakes.send(no_content_type).await,
        StatusCode::UNSUPPORTED_MEDIA_TYPE,
    )
    .await;

    for body in [
        json!({ "name": "Trip" }),
        json!({ "name": "Trip", "baseCurrency": "EUR", "permisions": {} }),
    ] {
        let response = send(&fakes, Method::POST, "/api/v1/groups", Some(body)).await;
        let body = problem(response, StatusCode::UNPROCESSABLE_ENTITY).await;
        assert!(body["detail"].as_str().unwrap().contains("field"), "{body}");
    }
}

#[tokio::test]
async fn owners_change_the_settings_with_the_current_version() {
    let fakes = Fakes::new();
    let trip = create_trip(&fakes).await;
    let change = json!({
        "version": 1,
        "name": "Rome",
        "permissions": {
            "membersCanInvite": false,
            "membersCanManageMembers": false,
            "membersCanEditAllEntries": true,
        },
    });
    let response = send(
        &fakes,
        Method::PATCH,
        &group_path(&trip),
        Some(change.clone()),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    let body = json_body(response).await;
    assert_eq!(body["name"], "Rome");
    assert_eq!(body["version"], 2);
    assert_eq!(body["permissions"]["membersCanInvite"], false);

    let response = send(&fakes, Method::PATCH, &group_path(&trip), Some(change)).await;
    let body = problem(response, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "version_conflict");
}

#[tokio::test]
async fn the_base_currency_is_locked_once_there_are_entries() {
    let fakes = Fakes::new();
    let trip = create_trip(&fakes).await;
    let id = GroupId::from_uuid(trip["id"].as_str().unwrap().parse().unwrap());
    fakes.groups.add_entries(id);
    let response = send(
        &fakes,
        Method::PATCH,
        &group_path(&trip),
        Some(json!({ "version": 1, "baseCurrency": "CHF" })),
    )
    .await;
    let body = problem(response, StatusCode::CONFLICT).await;
    assert_eq!(body["code"], "base_currency_locked");
}

/// Bob's group with Alice as an ordinary member; members may not manage
/// members.
fn bobs_strict_group(fakes: &Fakes) -> (String, String) {
    let created = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Bob's flat").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions {
                members_can_manage_members: false,
                ..GroupPermissions::default()
            },
            categories: Vec::new(),
        },
        &user(2, "Bob"),
    );
    fakes
        .groups
        .add_user(created.group.id, &user(1, "Alice"), Role::Member);
    let bob = created.members[0].id;
    (
        format!("/api/v1/groups/{}", created.group.id),
        format!("/api/v1/groups/{}/members/{bob}", created.group.id),
    )
}

#[tokio::test]
async fn members_are_refused_what_their_role_does_not_allow() {
    let fakes = Fakes::new();
    let (group, bob) = bobs_strict_group(&fakes);
    for (method, path, body) in [
        (
            Method::PATCH,
            group.clone(),
            Some(json!({ "version": 1, "name": "Mine" })),
        ),
        (Method::DELETE, format!("{group}?version=1"), None),
        (
            Method::POST,
            format!("{group}/members"),
            Some(json!({ "displayName": "Carol" })),
        ),
        (Method::DELETE, format!("{bob}?version=1"), None),
    ] {
        let response = send(&fakes, method.clone(), &path, body).await;
        let body = problem(response, StatusCode::FORBIDDEN).await;
        assert_eq!(body["code"], "forbidden", "{method} {path}");
    }
}

#[tokio::test]
async fn deleting_needs_the_version() {
    let fakes = Fakes::new();
    let trip = create_trip(&fakes).await;
    let path = group_path(&trip);
    let response = send(&fakes, Method::DELETE, &path, None).await;
    problem(response, StatusCode::BAD_REQUEST).await;

    let response = send(&fakes, Method::DELETE, &format!("{path}?version=1"), None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    let response = send(&fakes, Method::GET, &path, None).await;
    problem(response, StatusCode::NOT_FOUND).await;
}

#[tokio::test]
async fn manages_placeholders_and_roles() {
    let fakes = Fakes::new();
    let trip = create_trip(&fakes).await;
    let members = format!("{}/members", group_path(&trip));
    let response = send(
        &fakes,
        Method::POST,
        &members,
        Some(json!({ "displayName": "Carol" })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let carol = json_body(response).await;
    assert_eq!(carol["displayName"], "Carol");
    assert_eq!(carol["placeholder"], true);
    assert_eq!(carol["role"], "member");
    let carol_path = format!("{members}/{}", carol["id"].as_str().unwrap());

    let response = send(
        &fakes,
        Method::PATCH,
        &carol_path,
        Some(json!({ "version": 1, "displayName": "Caroline" })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await["displayName"], "Caroline");

    let response = send(
        &fakes,
        Method::PATCH,
        &carol_path,
        Some(json!({ "version": 2, "role": "owner" })),
    )
    .await;
    let body = problem(response, StatusCode::UNPROCESSABLE_ENTITY).await;
    assert_eq!(body["code"], "placeholder_cannot_own");

    let response = send(
        &fakes,
        Method::DELETE,
        &format!("{carol_path}?version=2"),
        None,
    )
    .await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
}

#[tokio::test]
async fn the_last_owner_stays() {
    let fakes = Fakes::new();
    let trip = create_trip(&fakes).await;
    let me = format!(
        "{}/members/{}",
        group_path(&trip),
        trip["me"].as_str().unwrap()
    );
    let users_name = send(
        &fakes,
        Method::PATCH,
        &me,
        Some(json!({ "version": 1, "displayName": "Ally" })),
    )
    .await;
    let body = problem(users_name, StatusCode::UNPROCESSABLE_ENTITY).await;
    assert_eq!(body["code"], "not_a_placeholder");

    let step_down = send(
        &fakes,
        Method::PATCH,
        &me,
        Some(json!({ "version": 1, "role": "member" })),
    )
    .await;
    let leave = send(&fakes, Method::DELETE, &format!("{me}?version=1"), None).await;
    for response in [step_down, leave] {
        let body = problem(response, StatusCode::CONFLICT).await;
        assert_eq!(body["code"], "last_owner");
    }
}

#[tokio::test]
async fn storage_failures_are_internal_errors() {
    let fakes = Fakes::new();
    fakes.groups.broken.store(true, Ordering::SeqCst);
    let response = send(&fakes, Method::GET, "/api/v1/groups", None).await;
    let body = problem(response, StatusCode::INTERNAL_SERVER_ERROR).await;
    assert_eq!(body.get("detail"), None, "no internal details: {body}");
}

#[tokio::test]
async fn unsupported_methods_get_405() {
    let response = send(&Fakes::new(), Method::PUT, "/api/v1/groups", None).await;
    problem(response, StatusCode::METHOD_NOT_ALLOWED).await;
}

#[tokio::test]
async fn serves_the_openapi_document() {
    let response = Fakes::new()
        .send(
            Request::get("/api/v1/openapi.json")
                .body(Body::empty())
                .unwrap(),
        )
        .await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/json"
    );
    let body = to_bytes(response.into_body(), 1 << 20).await.unwrap();
    let document: Value = serde_json::from_slice(&body).unwrap();
    assert_eq!(document["openapi"], "3.1.0");
    assert_eq!(document, serde_json::to_value(api::openapi()).unwrap());
}

#[tokio::test]
async fn too_large_bodies_say_so() {
    let fakes = Fakes::new();
    let name = "x".repeat(3 << 20);
    let response = send(
        &fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": name, "baseCurrency": "EUR" })),
    )
    .await;
    let body = problem(response, StatusCode::PAYLOAD_TOO_LARGE).await;
    assert_eq!(body["title"], "Request too large");
}

#[tokio::test]
async fn a_group_made_on_a_device_brings_its_categories() {
    let fakes = Fakes::new();
    let category = "0190a000-0000-7000-8000-000000000200";
    let body = |categories: Value| {
        json!({
            "id": "0190a000-0000-7000-8000-000000000100",
            "memberId": "0190a000-0000-7000-8000-000000000001",
            "name": "Hut",
            "baseCurrency": "EUR",
            "categories": categories,
        })
    };
    // Two of the same name are refused, the whole group with them.
    let twice = json!([
        { "id": category, "name": "Ski" },
        { "id": "0190a000-0000-7000-8000-000000000201", "name": "SKI" },
    ]);
    let refused = send(&fakes, Method::POST, "/api/v1/groups", Some(body(twice))).await;
    assert_eq!(
        problem(refused, StatusCode::CONFLICT).await["code"],
        "name_taken"
    );

    let own = json!([
        { "id": category, "name": "Skipass", "icon": "ski" },
        {
            "id": "0190a000-0000-7000-8000-000000000202",
            "name": "Miete",
            "icon": "key",
            "template": "rent",
        },
    ]);
    let response = send(&fakes, Method::POST, "/api/v1/groups", Some(body(own))).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let request = Request::builder()
        .uri("/api/v1/groups/0190a000-0000-7000-8000-000000000100/categories")
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::empty())
        .unwrap();
    let categories = json_body(fakes.send(request).await).await;
    // Only those it brought: none of the host's. A copy of a default one
    // has no creator.
    assert_eq!(
        categories,
        json!([
            {
                "id": "0190a000-0000-7000-8000-000000000202",
                "key": null,
                "name": "Miete",
                "icon": "key",
                "createdBy": null,
                "version": 1,
            },
            {
                "id": category,
                "key": null,
                "name": "Skipass",
                "icon": "ski",
                "createdBy": "0190a000-0000-7000-8000-000000000001",
                "version": 1,
            },
        ])
    );
}
