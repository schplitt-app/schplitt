//! HTTP behaviour of the category routes, with groups and categories in
//! memory. The fake verifier signs every request with "Bearer good" in as
//! Alice.

mod support;

use application::ports::{CategoryRepository, NewGroup};
use application::testing::user;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{CategoryName, Currency, GroupPermissions, Name, Role};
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

/// Asserts a problem response and returns its `code`.
async fn problem_code(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    json_body(response).await["code"].clone()
}

/// Alice's group "Trip"; returns the path of its categories and Alice's
/// member ID.
async fn alices_trip(fakes: &Fakes) -> (String, Value) {
    let response = send(
        fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Trip", "baseCurrency": "EUR" })),
    )
    .await;
    let trip = json_body(response).await;
    let path = format!("/api/v1/groups/{}/categories", trip["id"].as_str().unwrap());
    (path, trip["me"].clone())
}

async fn add(fakes: &Fakes, path: &str, name: &str) -> Value {
    let response = send(fakes, Method::POST, path, Some(json!({ "name": name }))).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    json_body(response).await
}

#[tokio::test]
async fn lists_built_in_categories_then_the_groups_own() {
    let fakes = Fakes::new();
    let (path, me) = alices_trip(&fakes).await;
    let fuel = add(&fakes, &path, "  Fuel ").await;
    assert_eq!(
        fuel,
        json!({
            "id": fuel["id"],
            "key": null,
            "name": "Fuel",
            "icon": null,
            "createdBy": me,
            "version": 1,
        })
    );

    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::OK);
    let categories = json_body(response).await;
    assert_eq!(
        categories[0],
        json!({
            "id": "00000000-0000-7000-8000-000000000001",
            "key": "groceries",
            "name": null,
            "icon": null,
            "createdBy": null,
            "version": 1,
        })
    );
    assert_eq!(categories[1]["key"], "other");
    assert_eq!(categories[2], fuel);
}

#[tokio::test]
async fn renames_and_deletes_with_the_version() {
    let fakes = Fakes::new();
    let (path, _) = alices_trip(&fakes).await;
    let fuel = add(&fakes, &path, "Fuel").await;
    let fuel_path = format!("{path}/{}", fuel["id"].as_str().unwrap());

    let response = send(
        &fakes,
        Method::PATCH,
        &fuel_path,
        Some(json!({ "version": 1, "name": "Petrol" })),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    let petrol = json_body(response).await;
    assert_eq!(
        (&petrol["name"], &petrol["version"]),
        (&json!("Petrol"), &json!(2))
    );

    let outdated = send(
        &fakes,
        Method::DELETE,
        &format!("{fuel_path}?version=1"),
        None,
    )
    .await;
    assert_eq!(
        problem_code(outdated, StatusCode::CONFLICT).await,
        "version_conflict"
    );
    let deleted = send(
        &fakes,
        Method::DELETE,
        &format!("{fuel_path}?version=2"),
        None,
    )
    .await;
    assert_eq!(deleted.status(), StatusCode::NO_CONTENT);
    let categories = json_body(send(&fakes, Method::GET, &path, None).await).await;
    assert_eq!(categories.as_array().unwrap().len(), 2);
}

#[tokio::test]
async fn refuses_taken_and_invalid_names() {
    let fakes = Fakes::new();
    let (path, _) = alices_trip(&fakes).await;
    add(&fakes, &path, "Fuel").await;

    let taken = send(&fakes, Method::POST, &path, Some(json!({ "name": "FUEL" }))).await;
    assert_eq!(
        problem_code(taken, StatusCode::CONFLICT).await,
        "name_taken"
    );
    for name in ["", &"x".repeat(51), "Fu\u{202E}el"] {
        let invalid = send(&fakes, Method::POST, &path, Some(json!({ "name": name }))).await;
        assert_eq!(
            problem_code(invalid, StatusCode::UNPROCESSABLE_ENTITY).await,
            "invalid_name"
        );
    }
}

#[tokio::test]
async fn built_in_categories_keep_their_name() {
    let fakes = Fakes::new();
    let (path, _) = alices_trip(&fakes).await;
    let groceries = format!("{path}/00000000-0000-7000-8000-000000000001");

    let renamed = send(
        &fakes,
        Method::PATCH,
        &groceries,
        Some(json!({ "version": 1, "name": "Food" })),
    )
    .await;
    assert_eq!(
        problem_code(renamed, StatusCode::UNPROCESSABLE_ENTITY).await,
        "built_in_category"
    );
}

#[tokio::test]
async fn built_in_categories_are_deleted_and_restored() {
    let fakes = Fakes::new();
    let (path, _) = alices_trip(&fakes).await;
    let groceries = format!("{path}/00000000-0000-7000-8000-000000000001");

    let deleted = send(
        &fakes,
        Method::DELETE,
        &format!("{groceries}?version=1"),
        None,
    )
    .await;
    assert_eq!(deleted.status(), StatusCode::NO_CONTENT);
    let left = json_body(send(&fakes, Method::GET, &path, None).await).await;
    assert!(
        left.as_array()
            .unwrap()
            .iter()
            .all(|c| c["key"] != "groceries")
    );

    let restored = send(&fakes, Method::POST, &format!("{groceries}/restore"), None).await;
    assert_eq!(restored.status(), StatusCode::OK);
    let restored = json_body(restored).await;
    assert_eq!(restored["key"], "groceries");
    assert_eq!(restored["version"], 1);
    let all = json_body(send(&fakes, Method::GET, &path, None).await).await;
    assert_eq!(all[0], restored);

    let own = add(&fakes, &path, "Fuel").await;
    let own = send(
        &fakes,
        Method::POST,
        &format!("{path}/{}/restore", own["id"].as_str().unwrap()),
        None,
    )
    .await;
    assert_eq!(own.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn strict_groups_let_members_change_only_their_own_categories() {
    let fakes = Fakes::new();
    let bob = user(2, "Bob");
    let flat = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Flat").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions {
                members_can_edit_all_entries: false,
                ..GroupPermissions::default()
            },
        },
        &bob,
    );
    let path = format!("/api/v1/groups/{}/categories", flat.group.id);
    let bobs = fakes
        .groups
        .add(
            flat.group.id,
            None,
            &CategoryName::parse("Cleaning").unwrap(),
            None,
            bob.id,
        )
        .await
        .unwrap();

    // Alice is not a member yet: the group does not exist for her.
    let stranger = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(stranger.status(), StatusCode::NOT_FOUND);

    fakes
        .groups
        .add_user(flat.group.id, &user(1, "Alice"), Role::Member);
    let forbidden = send(
        &fakes,
        Method::PATCH,
        &format!("{path}/{}", bobs.id),
        Some(json!({ "version": 1, "name": "Cleaner" })),
    )
    .await;
    assert_eq!(
        problem_code(forbidden, StatusCode::FORBIDDEN).await,
        "forbidden"
    );

    let alices = add(&fakes, &path, "Plants").await;
    let renamed = send(
        &fakes,
        Method::PATCH,
        &format!("{path}/{}", alices["id"].as_str().unwrap()),
        Some(json!({ "version": 1, "name": "Garden" })),
    )
    .await;
    assert_eq!(renamed.status(), StatusCode::OK);
}

#[tokio::test]
async fn unknown_categories_and_fields_get_problems() {
    let fakes = Fakes::new();
    let (path, _) = alices_trip(&fakes).await;

    let unknown = send(
        &fakes,
        Method::PATCH,
        &format!("{path}/0190f0a0-0000-7000-8000-000000000000"),
        Some(json!({ "version": 1, "name": "Fuel" })),
    )
    .await;
    assert_eq!(unknown.status(), StatusCode::NOT_FOUND);
    let extra = send(
        &fakes,
        Method::POST,
        &path,
        Some(json!({ "name": "Fuel", "key": "fuel" })),
    )
    .await;
    assert_eq!(extra.status(), StatusCode::UNPROCESSABLE_ENTITY);
    let no_version = send(
        &fakes,
        Method::DELETE,
        &format!("{path}/{}", uuid::Uuid::nil()),
        None,
    )
    .await;
    assert_eq!(no_version.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn own_categories_have_an_icon() {
    let fakes = Fakes::new();
    let (path, _) = alices_trip(&fakes).await;
    let added = send(
        &fakes,
        Method::POST,
        &path,
        Some(json!({ "name": "Ski pass", "icon": "ski" })),
    )
    .await;
    assert_eq!(added.status(), StatusCode::CREATED);
    let added = json_body(added).await;
    assert_eq!(added["icon"], "ski");
    let without = add(&fakes, &path, "Fuel").await;
    assert_eq!(without["icon"], Value::Null);

    let renamed = send(
        &fakes,
        Method::PATCH,
        &format!("{path}/{}", added["id"].as_str().unwrap()),
        Some(json!({ "version": 1, "name": "Lift pass" })),
    )
    .await;
    assert_eq!(json_body(renamed).await["icon"], "ski");
    let invalid = send(
        &fakes,
        Method::POST,
        &path,
        Some(json!({ "name": "Tolls", "icon": "Toll Road" })),
    )
    .await;
    assert_eq!(
        problem_code(invalid, StatusCode::UNPROCESSABLE_ENTITY).await,
        "invalid_icon"
    );
    let all = json_body(send(&fakes, Method::GET, &path, None).await).await;
    assert_eq!(all[0]["icon"], Value::Null);
}
