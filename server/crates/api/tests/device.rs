//! HTTP behaviour of the device and group notification routes, with
//! everything in memory. The fake verifier signs every request with
//! "Bearer good" in as Alice.

mod support;

use application::ports::{DeviceRepository, NewGroup};
use application::testing::user;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{Currency, DeviceId, GroupPermissions, Name, PushAddress, Transport};
use serde_json::{Value, json};
use support::{Fakes, header_of, json_body};
use uuid::Uuid;

const DEVICE: &str = "/api/v1/devices/0190a000-0000-7000-8000-000000000001";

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

async fn problem_code(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    json_body(response).await["code"].clone()
}

/// 65 bytes starting with 4 and 16 bytes, in base64url without padding.
fn web_push_keys() -> Value {
    json!({
        "p256dh": format!("BA{}", "A".repeat(85)),
        "auth": "AAAAAAAAAAAAAAAAAAAAAA",
    })
}

fn all_on() -> Value {
    json!({
        "newExpenses": true,
        "changedExpenses": true,
        "payments": true,
        "newMembers": true,
        "paymentReminders": true,
    })
}

#[tokio::test]
async fn registers_updates_and_deletes_a_device() {
    let fakes = Fakes::new();
    let fcm = json!({ "transport": "fcm", "token": "fGcm:APA91b" });
    let response = send(&fakes, Method::PUT, DEVICE, Some(fcm)).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    assert_eq!(
        json_body(response).await,
        json!({
            "id": "0190a000-0000-7000-8000-000000000001",
            "transport": "fcm",
            "notifications": all_on(),
        })
    );

    let quiet = json!({
        "newExpenses": true,
        "changedExpenses": false,
        "payments": true,
        "newMembers": false,
        "paymentReminders": true,
    });
    let response = send(
        &fakes,
        Method::PUT,
        &format!("{DEVICE}/notifications"),
        Some(quiet.clone()),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await["notifications"], quiet);

    // The app switches to UnifiedPush; the settings stay.
    let unifiedpush = json!({
        "transport": "unifiedpush",
        "token": "https://ntfy.example/upAbc",
        "webPushKeys": web_push_keys(),
    });
    let response = send(&fakes, Method::PUT, DEVICE, Some(unifiedpush)).await;
    assert_eq!(response.status(), StatusCode::OK);
    let body = json_body(response).await;
    assert_eq!(body["transport"], "unifiedpush");
    assert_eq!(body["notifications"], quiet);
    let stored = fakes.devices.all();
    assert_eq!(stored[0].address.token(), "https://ntfy.example/upAbc");
    assert_eq!(stored[0].address.web_push_keys().unwrap().p256dh()[0], 4);

    let response = send(&fakes, Method::GET, DEVICE, None).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await["transport"], "unifiedpush");

    let response = send(&fakes, Method::DELETE, DEVICE, None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    for method in [Method::GET, Method::DELETE] {
        let response = send(&fakes, method, DEVICE, None).await;
        assert_eq!(response.status(), StatusCode::NOT_FOUND);
    }
    let response = send(
        &fakes,
        Method::PUT,
        &format!("{DEVICE}/notifications"),
        Some(all_on()),
    )
    .await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn refuses_invalid_registrations() {
    let fakes = Fakes::new();
    let endpoint = "https://ntfy.example/up";
    for (path, body, code) in [
        (
            "/api/v1/devices/0190a000-0000-4000-8000-000000000001",
            json!({ "transport": "fcm", "token": "a" }),
            "invalid_id",
        ),
        (
            DEVICE,
            json!({ "transport": "fcm", "token": "" }),
            "invalid_push_token",
        ),
        (
            DEVICE,
            json!({ "transport": "apns", "token": "xyz" }),
            "invalid_push_token",
        ),
        (
            DEVICE,
            json!({ "transport": "unifiedpush", "token": "http://ntfy.example/up", "webPushKeys": web_push_keys() }),
            "invalid_push_endpoint",
        ),
        (
            DEVICE,
            json!({ "transport": "unifiedpush", "token": endpoint }),
            "invalid_web_push_keys",
        ),
        (
            DEVICE,
            json!({ "transport": "fcm", "token": "a", "webPushKeys": web_push_keys() }),
            "invalid_web_push_keys",
        ),
        (
            DEVICE,
            json!({ "transport": "unifiedpush", "token": endpoint, "webPushKeys": { "p256dh": "!!", "auth": "AA" } }),
            "invalid_web_push_keys",
        ),
    ] {
        let response = send(&fakes, Method::PUT, path, Some(body.clone())).await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            code,
            "{body}"
        );
    }
    let unknown = json!({ "transport": "gcm", "token": "a" });
    let response = send(&fakes, Method::PUT, DEVICE, Some(unknown)).await;
    assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(fakes.devices.all(), []);
}

#[tokio::test]
async fn another_users_device_is_taken_and_hidden() {
    let fakes = Fakes::new();
    let bobs = DeviceId::from_uuid(Uuid::parse_str(&DEVICE[16..]).unwrap());
    let address = PushAddress::new(Transport::Fcm, "bobs", None).unwrap();
    fakes
        .devices
        .register(user(2, "Bob").id, bobs, &address)
        .await
        .unwrap();

    let fcm = json!({ "transport": "fcm", "token": "alices" });
    let response = send(&fakes, Method::PUT, DEVICE, Some(fcm)).await;
    assert_eq!(
        problem_code(response, StatusCode::CONFLICT).await,
        "id_taken"
    );
    for method in [Method::GET, Method::DELETE] {
        let response = send(&fakes, method, DEVICE, None).await;
        assert_eq!(response.status(), StatusCode::NOT_FOUND);
    }
    assert_eq!(fakes.devices.all()[0].address.token(), "bobs");
}

#[tokio::test]
async fn members_mute_and_unmute_a_group() {
    let fakes = Fakes::new();
    let response = send(
        &fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Trip", "baseCurrency": "EUR" })),
    )
    .await;
    let trip = json_body(response).await;
    let path = format!(
        "/api/v1/groups/{}/notifications",
        trip["id"].as_str().unwrap()
    );
    let muted = async |expected: bool| {
        let response = send(&fakes, Method::GET, &path, None).await;
        assert_eq!(response.status(), StatusCode::OK);
        assert_eq!(json_body(response).await, json!({ "muted": expected }));
    };
    muted(false).await;

    let response = send(&fakes, Method::PUT, &path, Some(json!({ "muted": true }))).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await, json!({ "muted": true }));
    muted(true).await;

    let response = send(&fakes, Method::PUT, &path, Some(json!({ "muted": false }))).await;
    assert_eq!(response.status(), StatusCode::OK);
    muted(false).await;

    let response = send(&fakes, Method::PUT, &path, Some(json!({ "mute": true }))).await;
    assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
}

#[tokio::test]
async fn strangers_cannot_mute_a_group() {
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
    let path = format!("/api/v1/groups/{}/notifications", others.group.id);
    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
    let response = send(&fakes, Method::PUT, &path, Some(json!({ "muted": true }))).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}
