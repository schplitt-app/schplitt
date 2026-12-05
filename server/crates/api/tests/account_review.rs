//! HTTP behaviour of accounts waiting for approval (ADR 0004): what their
//! users may do, `GET /api/v1/me`, and `/api/v1/admin/accounts`.

mod support;

use application::testing::{AccountMail, user};
use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use chrono::TimeZone;
use domain::User;
use serde_json::{Value, json};
use support::{ADMIN_EMAIL, Fakes, json_body, user_id};

fn get(path: &str, token: &str) -> Request<Body> {
    Request::get(path)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn post(path: &str, token: &str) -> Request<Body> {
    Request::post(path)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

/// Bob, waiting since 1 January 2026.
fn bob_waits(fakes: &Fakes) -> User {
    let bob = User {
        email: Some("bob@example.com".to_owned()),
        ..user(user_id("bob").as_uuid().as_u128(), "Bob")
    };
    fakes.pending_accounts.wait(
        &bob,
        chrono::Utc.with_ymd_and_hms(2026, 1, 1, 9, 0, 0).unwrap(),
    );
    bob
}

#[tokio::test]
async fn a_waiting_user_only_sees_that_the_account_waits() {
    let fakes = Fakes::with_account_approval();

    let me = fakes.send(get("/api/v1/me", "bob")).await;
    assert_eq!(me.status(), StatusCode::OK);
    let me = json_body(me).await;
    assert_eq!(
        (&me["approved"], &me["admin"]),
        (&json!(false), &json!(false))
    );

    let groups = fakes.send(get("/api/v1/groups", "bob")).await;
    assert_eq!(groups.status(), StatusCode::FORBIDDEN);
    assert_eq!(json_body(groups).await["code"], "account_pending");
}

#[tokio::test]
async fn the_admins_hear_of_a_new_account_once() {
    let fakes = Fakes::with_account_approval();

    fakes.send(get("/api/v1/me", "bob")).await;
    fakes.send(get("/api/v1/groups", "bob")).await;

    assert_eq!(
        fakes.mailer.sent(),
        [AccountMail::Waiting {
            admins: vec![ADMIN_EMAIL.to_owned()],
            user: user_id("bob"),
        }]
    );
}

#[tokio::test]
async fn admins_need_no_approval() {
    let fakes = Fakes::with_account_approval();

    let me = json_body(fakes.send(get("/api/v1/me", "admin")).await).await;
    assert_eq!(
        (&me["approved"], &me["admin"]),
        (&json!(true), &json!(true))
    );
    let groups = fakes.send(get("/api/v1/groups", "admin")).await;
    assert_eq!(groups.status(), StatusCode::OK);
    assert_eq!(fakes.mailer.sent(), []);
}

#[tokio::test]
async fn without_approval_everyone_may_use_schplitt() {
    let fakes = Fakes::new();

    let me = json_body(fakes.send(get("/api/v1/me", "bob")).await).await;
    assert_eq!(
        (&me["approved"], &me["admin"]),
        (&json!(true), &json!(false))
    );
    assert_eq!(
        fakes.send(get("/api/v1/groups", "bob")).await.status(),
        StatusCode::OK
    );
}

#[tokio::test]
async fn admins_list_the_accounts_waiting() {
    let fakes = Fakes::with_account_approval();
    let bob = bob_waits(&fakes);

    let response = fakes
        .send(get("/api/v1/admin/accounts/pending", "admin"))
        .await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!([{
            "id": bob.id.as_uuid(),
            "displayName": "Bob",
            "email": "bob@example.com",
            "registeredAt": "2026-01-01T09:00:00Z",
        }])
    );
}

#[tokio::test]
async fn only_admins_review_accounts() {
    let fakes = Fakes::with_account_approval();
    let bob = bob_waits(&fakes);

    let list = fakes
        .send(get("/api/v1/admin/accounts/pending", "good"))
        .await;
    let approve = fakes
        .send(post(
            &format!("/api/v1/admin/accounts/{}/approve", bob.id),
            "good",
        ))
        .await;

    // Alice's account is older than approvals, so she may use Schplitt,
    // but she is no admin.
    assert_eq!(list.status(), StatusCode::FORBIDDEN);
    assert_eq!(json_body(list).await["code"], "forbidden");
    assert_eq!(approve.status(), StatusCode::FORBIDDEN);
}

#[tokio::test]
async fn approving_tells_the_user() {
    let fakes = Fakes::with_account_approval();
    let bob = bob_waits(&fakes);
    let path = format!("/api/v1/admin/accounts/{}/approve", bob.id);

    let response = fakes.send(post(&path, "admin")).await;

    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    assert_eq!(fakes.mailer.sent(), [AccountMail::Approved(bob.id)]);
    let again = fakes.send(post(&path, "admin")).await;
    assert_eq!(again.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn declining_deletes_the_account_and_tells_the_user() {
    let fakes = Fakes::with_account_approval();
    let bob = bob_waits(&fakes);

    let response = fakes
        .send(post(
            &format!("/api/v1/admin/accounts/{}/reject", bob.id),
            "admin",
        ))
        .await;

    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    assert_eq!(fakes.provider_accounts.deleted().len(), 1);
    assert_eq!(fakes.mailer.sent(), [AccountMail::Rejected(bob.id)]);
}

#[tokio::test]
async fn a_waiting_user_may_still_delete_the_account() {
    let fakes = Fakes::with_account_approval();

    let response = fakes
        .send(
            Request::delete("/api/v1/me")
                .header(header::AUTHORIZATION, "Bearer bob")
                .body(Body::empty())
                .unwrap(),
        )
        .await;

    assert_eq!(response.status(), StatusCode::OK);
    let body: Value = json_body(response).await;
    assert_eq!(body["providerAccount"], true);
}
