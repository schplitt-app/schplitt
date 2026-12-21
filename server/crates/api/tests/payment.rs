//! HTTP behaviour of the payment and balance routes, with everything in
//! memory. The fake verifier signs every request with "Bearer good" in as
//! Alice.

mod support;

use application::ports::NewGroup;
use application::testing::user;
use application::use_cases::AddPayment;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use chrono::NaiveDate;
use domain::{Currency, GroupPermissions, Money, Name, PaymentDetails, Role};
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

async fn problem_code(response: Response<Body>, status: StatusCode) -> Value {
    assert_eq!(response.status(), status);
    assert_eq!(
        header_of(&response, header::CONTENT_TYPE),
        "application/problem+json"
    );
    json_body(response).await["code"].clone()
}

/// Alice's group "Trip" in euros with the placeholder Carol.
struct Trip {
    group: String,
    alice: Value,
    carol: Value,
}

async fn alices_trip(fakes: &Fakes) -> Trip {
    let response = send(
        fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Trip", "baseCurrency": "EUR" })),
    )
    .await;
    let trip = json_body(response).await;
    let group = format!("/api/v1/groups/{}", trip["id"].as_str().unwrap());
    let response = send(
        fakes,
        Method::POST,
        &format!("{group}/members"),
        Some(json!({ "displayName": "Carol" })),
    )
    .await;
    let carol = json_body(response).await["id"].clone();
    Trip {
        group,
        alice: trip["me"].clone(),
        carol,
    }
}

impl Trip {
    fn payments(&self) -> String {
        format!("{}/payments", self.group)
    }

    /// Carol pays Alice 30 €.
    fn carol_pays(&self) -> Value {
        json!({
            "fromMemberId": self.carol,
            "toMemberId": self.alice,
            "amount": 3000,
            "currency": "EUR",
            "paidOn": "2026-11-02",
        })
    }

    fn carol_pays_with(&self, changes: Value) -> Value {
        let mut payment = self.carol_pays();
        let Value::Object(changes) = changes else {
            panic!("changes must be an object");
        };
        for (key, value) in changes {
            payment[key] = value;
        }
        payment
    }

    /// 90 € for dinner, paid by Alice and split equally with Carol.
    async fn dinner(&self, fakes: &Fakes) {
        let response = send(
            fakes,
            Method::POST,
            &format!("{}/expenses", self.group),
            Some(json!({
                "title": "Dinner",
                "spentOn": "2026-11-01",
                "amount": 9000,
                "currency": "EUR",
                "payers": [{ "memberId": self.alice, "amount": 9000 }],
                "splitMethod": "equal",
                "shares": [{ "memberId": self.alice }, { "memberId": self.carol }],
            })),
        )
        .await;
        assert_eq!(response.status(), StatusCode::CREATED);
    }

    async fn balances(&self, fakes: &Fakes) -> Value {
        let response = send(
            fakes,
            Method::GET,
            &format!("{}/balances", self.group),
            None,
        )
        .await;
        assert_eq!(response.status(), StatusCode::OK);
        json_body(response).await
    }
}

#[tokio::test]
async fn records_reads_changes_and_deletes_a_payment() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let response = send(
        &fakes,
        Method::POST,
        &trip.payments(),
        Some(trip.carol_pays_with(json!({ "note": "Cash" }))),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let location = header_of(&response, header::LOCATION).to_owned();
    let payment = json_body(response).await;
    let path = format!("{}/{}", trip.payments(), payment["id"].as_str().unwrap());
    assert_eq!(location, path);
    assert_eq!(
        payment,
        json!({
            "id": payment["id"],
            "fromMemberId": trip.carol,
            "toMemberId": trip.alice,
            "amount": 3000,
            "currency": "EUR",
            "exchangeRate": null,
            "rateSource": null,
            "baseAmount": 3000,
            "paidOn": "2026-11-02",
            "note": "Cash",
            "createdBy": trip.alice,
            "version": 1,
        })
    );

    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(json_body(response).await, payment);
    let response = send(&fakes, Method::GET, &trip.payments(), None).await;
    let page = json_body(response).await;
    assert_eq!(page["payments"], json!([payment]));
    assert_eq!(page["nextCursor"], Value::Null);

    let mut francs = trip.carol_pays_with(json!({
        "amount": 10000,
        "currency": "CHF",
        "exchangeRate": "1.0712",
    }));
    francs["version"] = json!(1);
    let response = send(&fakes, Method::PUT, &path, Some(francs.clone())).await;
    assert_eq!(response.status(), StatusCode::OK);
    let changed = json_body(response).await;
    assert_eq!(changed["baseAmount"], 10712);
    assert_eq!(changed["rateSource"], "manual");
    assert_eq!(changed["note"], Value::Null);
    assert_eq!(changed["version"], 2);

    let response = send(&fakes, Method::PUT, &path, Some(francs)).await;
    assert_eq!(
        problem_code(response, StatusCode::CONFLICT).await,
        "version_conflict"
    );
    let response = send(&fakes, Method::DELETE, &format!("{path}?version=2"), None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn invalid_payments_get_a_code() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let stranger = uuid::Uuid::from_u128(999).to_string();
    for (changes, code) in [
        (json!({ "toMemberId": trip.carol }), "same_member"),
        (json!({ "fromMemberId": stranger }), "unknown_member"),
        (json!({ "amount": 0 }), "invalid_amount"),
        (json!({ "currency": "VND" }), "exchange_rate_required"),
        (json!({ "exchangeRate": "1" }), "exchange_rate_not_allowed"),
        (json!({ "paidOn": "0000-01-01" }), "invalid_date"),
        (json!({ "note": "a\u{202E}b" }), "invalid_note"),
    ] {
        let response = send(
            &fakes,
            Method::POST,
            &trip.payments(),
            Some(trip.carol_pays_with(changes.clone())),
        )
        .await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            code,
            "{changes}"
        );
    }
}

#[tokio::test]
async fn balances_show_who_owes_whom_and_how_to_settle() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    assert_eq!(
        trip.balances(&fakes).await,
        json!({ "currency": "EUR", "balances": [], "transfers": [] })
    );

    trip.dinner(&fakes).await;
    let balances = trip.balances(&fakes).await;
    let mut expected = vec![
        json!({ "memberId": trip.alice, "amount": 4500 }),
        json!({ "memberId": trip.carol, "amount": -4500 }),
    ];
    expected.sort_by_key(|balance| balance["memberId"].as_str().unwrap().to_owned());
    assert_eq!(balances["balances"], json!(expected));
    assert_eq!(
        balances["transfers"],
        json!([{ "fromMemberId": trip.carol, "toMemberId": trip.alice, "amount": 4500 }])
    );

    // Carol settles by recording the suggested transfer.
    let response = send(
        &fakes,
        Method::POST,
        &trip.payments(),
        Some(trip.carol_pays_with(json!({ "amount": 4500 }))),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    assert_eq!(
        trip.balances(&fakes).await,
        json!({ "currency": "EUR", "balances": [], "transfers": [] })
    );
}

#[tokio::test]
async fn removed_members_keep_their_balance_and_can_settle_it() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    trip.dinner(&fakes).await;
    let carol = format!(
        "{}/members/{}?version=1",
        trip.group,
        trip.carol.as_str().unwrap()
    );
    let response = send(&fakes, Method::DELETE, &carol, None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);

    let balances = trip.balances(&fakes).await;
    assert!(
        balances["balances"]
            .as_array()
            .unwrap()
            .contains(&json!({ "memberId": trip.carol, "amount": -4500 }))
    );
    let response = send(
        &fakes,
        Method::POST,
        &trip.payments(),
        Some(trip.carol_pays_with(json!({ "amount": 4500 }))),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    assert_eq!(trip.balances(&fakes).await["balances"], json!([]));
}

#[tokio::test]
async fn strict_groups_let_members_change_only_their_own_payments() {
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
            categories: Vec::new(),
        },
        &bob,
    );
    let bob_member = flat.members[0].id;
    fakes
        .groups
        .add_user(flat.group.id, &user(1, "Alice"), Role::Member);
    let dave = fakes.groups.add_placeholder_now(flat.group.id, "Dave");
    // Bob records that Dave paid him; Alice is not involved.
    let paid = AddPayment::new(
        fakes.groups.clone(),
        fakes.groups.clone(),
        fakes.rates.clone(),
    )
    .execute(
        bob.id,
        flat.group.id,
        None,
        &PaymentDetails {
            from: dave.id,
            to: bob_member,
            amount: Money::new(2_000, Currency::from_code("EUR").unwrap()),
            rate: None,
            paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
            note: None,
        },
    )
    .await
    .unwrap();
    let path = format!(
        "/api/v1/groups/{}/payments/{}?version=1",
        flat.group.id, paid.id
    );
    let response = send(&fakes, Method::DELETE, &path, None).await;
    assert_eq!(
        problem_code(response, StatusCode::FORBIDDEN).await,
        "forbidden"
    );
}

#[tokio::test]
async fn strangers_see_neither_payments_nor_balances() {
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
    for resource in ["payments", "balances"] {
        let path = format!("/api/v1/groups/{}/{resource}", others.group.id);
        let response = send(&fakes, Method::GET, &path, None).await;
        assert_eq!(response.status(), StatusCode::NOT_FOUND);
    }
}
