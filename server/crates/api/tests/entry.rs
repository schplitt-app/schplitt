//! HTTP behaviour of the list of expenses and payments, with everything
//! in memory. The fake verifier signs every request with "Bearer good"
//! in as Alice.

mod support;

use application::ports::NewGroup;
use application::testing::user;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{Currency, GroupPermissions, Name};
use serde_json::{Value, json};
use support::{Fakes, category_id, header_of, json_body};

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

/// Alice's group "Trip" in euros with the placeholder Carol, a dinner on
/// 1 November split by both, groceries on 30 October Carol paid for
/// herself, and Carol paying Alice back on 2 November in cash.
struct Trip {
    group: String,
    alice: Value,
    carol: Value,
    dinner: Value,
    groceries: Value,
    /// The category "Lebensmittel" the group started with.
    groceries_category: String,
    payment: Value,
}

async fn post(fakes: &Fakes, path: &str, body: Value) -> Value {
    let response = send(fakes, Method::POST, path, Some(body)).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    json_body(response).await
}

async fn alices_trip(fakes: &Fakes) -> Trip {
    let trip = post(
        fakes,
        "/api/v1/groups",
        json!({ "name": "Trip", "baseCurrency": "EUR" }),
    )
    .await;
    let group = format!("/api/v1/groups/{}", trip["id"].as_str().unwrap());
    let alice = trip["me"].clone();
    let carol = post(
        fakes,
        &format!("{group}/members"),
        json!({ "displayName": "Carol" }),
    )
    .await["id"]
        .clone();
    let dinner = post(
        fakes,
        &format!("{group}/expenses"),
        json!({
            "title": "Dinner",
            "spentOn": "2026-11-01",
            "amount": 9000,
            "currency": "EUR",
            "payers": [{ "memberId": alice, "amount": 9000 }],
            "splitMethod": "equal",
            "shares": [{ "memberId": alice }, { "memberId": carol }],
            "note": "Bacalhau for two",
        }),
    )
    .await;
    let groceries_category = category_id(fakes, &group, "Lebensmittel").await;
    let groceries = post(
        fakes,
        &format!("{group}/expenses"),
        json!({
            "title": "Groceries",
            "categoryId": groceries_category,
            "spentOn": "2026-10-30",
            "amount": 2000,
            "currency": "EUR",
            "payers": [{ "memberId": carol, "amount": 2000 }],
            "splitMethod": "equal",
            "shares": [{ "memberId": carol }],
        }),
    )
    .await;
    let payment = post(
        fakes,
        &format!("{group}/payments"),
        json!({
            "fromMemberId": carol,
            "toMemberId": alice,
            "amount": 4500,
            "currency": "EUR",
            "paidOn": "2026-11-02",
            "note": "Cash",
        }),
    )
    .await;
    Trip {
        group,
        alice,
        carol,
        dinner,
        groceries,
        groceries_category,
        payment,
    }
}

impl Trip {
    async fn entries(&self, fakes: &Fakes, query: &str) -> Response<Body> {
        let path = format!("{}/entries{query}", self.group);
        send(fakes, Method::GET, &path, None).await
    }

    /// The IDs on the first page.
    async fn ids(&self, fakes: &Fakes, query: &str) -> Vec<String> {
        let response = self.entries(fakes, query).await;
        assert_eq!(response.status(), StatusCode::OK, "{query}");
        json_body(response).await["entries"]
            .as_array()
            .unwrap()
            .iter()
            .map(|entry| entry["id"].as_str().unwrap().to_owned())
            .collect()
    }
}

/// The object with `type` added in front.
fn tagged(kind: &str, object: &Value) -> Value {
    let mut tagged = object.clone();
    tagged["type"] = json!(kind);
    tagged
}

#[tokio::test]
async fn lists_expenses_and_payments_newest_first() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;

    let response = trip.entries(&fakes, "?limit=2").await;
    assert_eq!(response.status(), StatusCode::OK);
    let body = json_body(response).await;
    assert_eq!(
        body["entries"],
        json!([
            tagged("payment", &trip.payment),
            tagged("expense", &trip.dinner)
        ])
    );
    let cursor = body["nextCursor"].as_str().unwrap();
    assert_eq!(
        cursor,
        format!("2026-11-01_{}", trip.dinner["id"].as_str().unwrap())
    );

    let response = trip
        .entries(&fakes, &format!("?limit=2&cursor={cursor}"))
        .await;
    let body = json_body(response).await;
    assert_eq!(
        body,
        json!({ "entries": [tagged("expense", &trip.groceries)], "nextCursor": null })
    );
}

#[tokio::test]
async fn filters_by_text_category_member_and_period() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let id = |entry: &Value| entry["id"].as_str().unwrap().to_owned();
    let (dinner, groceries, payment) = (id(&trip.dinner), id(&trip.groceries), id(&trip.payment));
    let (dinner, groceries, payment) = (dinner.as_str(), groceries.as_str(), payment.as_str());
    let alice = trip.alice.as_str().unwrap();
    let carol = trip.carol.as_str().unwrap();

    assert_eq!(trip.ids(&fakes, "?q=BACALHAU").await, [dinner]);
    assert_eq!(trip.ids(&fakes, "?q=%20cash%20").await, [payment]);
    // Nothing left after trimming is no search.
    assert_eq!(trip.ids(&fakes, "?q=%20").await.len(), 3);
    assert_eq!(
        trip.ids(&fakes, &format!("?category={}", trip.groceries_category))
            .await,
        [groceries]
    );
    assert_eq!(trip.ids(&fakes, "?category=none").await, [dinner]);
    assert_eq!(
        trip.ids(&fakes, &format!("?member={alice}")).await,
        [payment, dinner]
    );
    assert_eq!(
        trip.ids(&fakes, &format!("?member={carol}&to=2026-11-01"))
            .await,
        [dinner, groceries]
    );
    assert_eq!(
        trip.ids(&fakes, "?from=2026-11-02&to=2026-11-02").await,
        [payment]
    );
    // A category or member the group does not know matches nothing.
    let unknown = "0190a000-0000-7000-8000-000000000000";
    assert_eq!(
        trip.ids(&fakes, &format!("?member={unknown}")).await,
        Vec::<String>::new()
    );
}

#[tokio::test]
async fn refuses_invalid_parameters() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let long = "a".repeat(101);
    for (query, code) in [
        (
            "?from=2026-11-02&to=2026-11-01".to_owned(),
            "invalid_period",
        ),
        ("?from=%2B10000-01-01".to_owned(), "invalid_date"),
        ("?category=food".to_owned(), "invalid_category"),
        (format!("?q={long}"), "invalid_search"),
        ("?limit=0".to_owned(), "invalid_limit"),
        ("?cursor=yesterday".to_owned(), "invalid_cursor"),
    ] {
        let response = trip.entries(&fakes, &query).await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            json!(code),
            "{query}"
        );
    }
    let response = trip.entries(&fakes, &format!("?q={}", &long[1..])).await;
    assert_eq!(response.status(), StatusCode::OK);
    for query in ["?from=yesterday", "?member=carol", "?colour=red"] {
        let response = trip.entries(&fakes, query).await;
        assert_eq!(response.status(), StatusCode::BAD_REQUEST, "{query}");
    }
}

#[tokio::test]
async fn strangers_see_no_entries() {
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
    let path = format!("/api/v1/groups/{}/entries", others.group.id);
    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}
