//! HTTP behaviour of the statistics route, with everything in memory. The
//! fake verifier signs every request with "Bearer good" in as Alice.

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

/// Alice's group "Trip" in euros with the placeholder Carol.
struct Trip {
    group: String,
    alice: Value,
    carol: Value,
    /// The category "Lebensmittel" the group started with.
    groceries: String,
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
    let groceries = category_id(fakes, &group, "Lebensmittel").await;
    Trip {
        group,
        alice: trip["me"].clone(),
        carol,
        groceries,
    }
}

impl Trip {
    async fn record(&self, fakes: &Fakes, expense: Value) {
        let response = send(
            fakes,
            Method::POST,
            &format!("{}/expenses", self.group),
            Some(expense),
        )
        .await;
        assert_eq!(response.status(), StatusCode::CREATED);
    }

    /// 90 € for dinner on 1 November, paid by Alice and split equally
    /// with Carol; 20 € for groceries on 30 October, paid by Carol for
    /// Alice alone.
    async fn dinner_and_groceries(&self, fakes: &Fakes) {
        self.record(
            fakes,
            json!({
                "title": "Dinner",
                "spentOn": "2026-11-01",
                "amount": 9000,
                "currency": "EUR",
                "payers": [{ "memberId": self.alice, "amount": 9000 }],
                "splitMethod": "equal",
                "shares": [{ "memberId": self.alice }, { "memberId": self.carol }],
            }),
        )
        .await;
        self.record(
            fakes,
            json!({
                "title": "Groceries",
                "categoryId": self.groceries,
                "spentOn": "2026-10-30",
                "amount": 2000,
                "currency": "EUR",
                "payers": [{ "memberId": self.carol, "amount": 2000 }],
                "splitMethod": "equal",
                "shares": [{ "memberId": self.alice }],
            }),
        )
        .await;
    }

    async fn statistics(&self, fakes: &Fakes, query: &str) -> Response<Body> {
        let path = format!("{}/statistics{query}", self.group);
        send(fakes, Method::GET, &path, None).await
    }

    async fn total(&self, fakes: &Fakes, query: &str) -> Value {
        let response = self.statistics(fakes, query).await;
        assert_eq!(response.status(), StatusCode::OK);
        json_body(response).await["total"].clone()
    }
}

#[tokio::test]
async fn sums_expenses_by_category_month_and_member() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let response = trip.statistics(&fakes, "").await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(
        json_body(response).await,
        json!({ "currency": "EUR", "total": 0, "categories": [], "months": [], "members": [] })
    );

    trip.dinner_and_groceries(&fakes).await;
    let response = trip.statistics(&fakes, "").await;
    assert_eq!(response.status(), StatusCode::OK);
    let body = json_body(response).await;
    let groceries = trip.groceries.clone();
    assert_eq!(body["currency"], "EUR");
    assert_eq!(body["total"], 11_000);
    assert_eq!(
        body["categories"],
        json!([
            { "categoryId": null, "amount": 9000 },
            { "categoryId": groceries, "amount": 2000 },
        ])
    );
    assert_eq!(
        body["months"],
        json!([
            {
                "month": "2026-10",
                "amount": 2000,
                "categories": [{ "categoryId": groceries, "amount": 2000 }],
            },
            {
                "month": "2026-11",
                "amount": 9000,
                "categories": [{ "categoryId": null, "amount": 9000 }],
            },
        ])
    );
    let mut members = vec![
        json!({ "memberId": trip.alice, "paid": 9000, "share": 6500 }),
        json!({ "memberId": trip.carol, "paid": 2000, "share": 4500 }),
    ];
    members.sort_by_key(|member| member["memberId"].as_str().unwrap().to_owned());
    assert_eq!(body["members"], json!(members));
}

#[tokio::test]
async fn filters_by_period_category_and_member() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    trip.dinner_and_groceries(&fakes).await;
    let groceries = trip.groceries.clone();
    let carol = trip.carol.as_str().unwrap();

    assert_eq!(trip.total(&fakes, "?from=2026-11-01").await, 9000);
    assert_eq!(trip.total(&fakes, "?to=2026-10-31").await, 2000);
    assert_eq!(
        trip.total(&fakes, "?from=2026-11-01&to=2026-11-01").await,
        9000
    );
    assert_eq!(
        trip.total(&fakes, &format!("?category={groceries}")).await,
        2000
    );
    assert_eq!(trip.total(&fakes, "?category=none").await, 9000);
    // A category or member the group does not know counts nothing.
    let unknown = "0190a000-0000-7000-8000-000000000000";
    assert_eq!(trip.total(&fakes, &format!("?category={unknown}")).await, 0);
    assert_eq!(trip.total(&fakes, &format!("?member={unknown}")).await, 0);

    let response = trip.statistics(&fakes, &format!("?member={carol}")).await;
    let body = json_body(response).await;
    assert_eq!(body["total"], 4500);
    assert_eq!(
        body["members"],
        json!([{ "memberId": carol, "paid": 2000, "share": 4500 }])
    );
}

#[tokio::test]
async fn refuses_invalid_filters() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    for (query, status, code) in [
        (
            "?from=2026-11-02&to=2026-11-01",
            StatusCode::UNPROCESSABLE_ENTITY,
            json!("invalid_period"),
        ),
        (
            "?from=%2B10000-01-01",
            StatusCode::UNPROCESSABLE_ENTITY,
            json!("invalid_date"),
        ),
        (
            "?category=food",
            StatusCode::UNPROCESSABLE_ENTITY,
            json!("invalid_category"),
        ),
    ] {
        let response = trip.statistics(&fakes, query).await;
        assert_eq!(problem_code(response, status).await, code, "{query}");
    }
    for query in ["?from=yesterday", "?member=carol", "?colour=red"] {
        let response = trip.statistics(&fakes, query).await;
        assert_eq!(response.status(), StatusCode::BAD_REQUEST, "{query}");
    }
}

#[tokio::test]
async fn strangers_see_no_statistics() {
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
    let path = format!("/api/v1/groups/{}/statistics", others.group.id);
    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}
