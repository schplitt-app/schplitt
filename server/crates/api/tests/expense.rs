//! HTTP behaviour of the expense routes, with groups and expenses in
//! memory. The fake verifier signs every request with "Bearer good" in as
//! Alice.

mod support;

use application::ports::NewGroup;
use application::testing::user;
use application::use_cases::AddExpense;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use chrono::NaiveDate;
use domain::{
    Currency, ExpenseDetails, ExpenseTitle, GroupPermissions, MemberId, Money, Name, Payers, Role,
    Split,
};
use serde_json::{Value, json};
use support::{Fakes, category_id, header_of, json_body};
use uuid::Uuid;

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

/// Alice's group "Trip" in euros with the placeholder Carol.
struct Trip {
    group: String,
    expenses: String,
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
        expenses: format!("{group}/expenses"),
        group,
        alice: trip["me"].clone(),
        carol,
    }
}

impl Trip {
    /// 90 € for dinner, paid by Alice and split equally with Carol.
    fn dinner(&self) -> Value {
        json!({
            "title": "Dinner",
            "spentOn": "2026-11-01",
            "amount": 9000,
            "currency": "EUR",
            "payers": [{ "memberId": self.alice, "amount": 9000 }],
            "splitMethod": "equal",
            "shares": [{ "memberId": self.alice }, { "memberId": self.carol }],
        })
    }

    fn dinner_with(&self, changes: Value) -> Value {
        let mut dinner = self.dinner();
        let Value::Object(changes) = changes else {
            panic!("changes must be an object");
        };
        for (key, value) in changes {
            dinner[key] = value;
        }
        dinner
    }

    async fn create(&self, fakes: &Fakes, expense: Value) -> Value {
        let response = send(fakes, Method::POST, &self.expenses, Some(expense)).await;
        assert_eq!(response.status(), StatusCode::CREATED);
        json_body(response).await
    }

    fn path(&self, expense: &Value) -> String {
        format!("{}/{}", self.expenses, expense["id"].as_str().unwrap())
    }
}

#[tokio::test]
async fn records_reads_changes_and_deletes_an_expense() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let groceries = category_id(&fakes, &trip.group, "Lebensmittel").await;
    let response = send(
        &fakes,
        Method::POST,
        &trip.expenses,
        Some(trip.dinner_with(json!({
            "title": "  Dinner ",
            "categoryId": groceries,
            "note": "Pizza\r\nand wine",
        }))),
    )
    .await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let location = header_of(&response, header::LOCATION).to_owned();
    let dinner = json_body(response).await;
    assert_eq!(location, trip.path(&dinner));
    let mut shares = vec![
        json!({ "memberId": trip.alice, "value": null, "amount": 4500, "baseAmount": 4500 }),
        json!({ "memberId": trip.carol, "value": null, "amount": 4500, "baseAmount": 4500 }),
    ];
    shares.sort_by_key(|share| share["memberId"].as_str().unwrap().to_owned());
    assert_eq!(
        dinner,
        json!({
            "id": dinner["id"],
            "title": "Dinner",
            "categoryId": groceries,
            "spentOn": "2026-11-01",
            "amount": 9000,
            "currency": "EUR",
            "exchangeRate": null,
            "rateSource": null,
            "baseAmount": 9000,
            "payers": [{ "memberId": trip.alice, "amount": 9000, "baseAmount": 9000 }],
            "splitMethod": "equal",
            "shares": shares,
            "note": "Pizza\nand wine",
            "createdBy": trip.alice,
            "version": 1,
            "receiptCount": 0,
        })
    );

    let response = send(&fakes, Method::GET, &trip.path(&dinner), None).await;
    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(json_body(response).await, dinner);

    let mut lunch = trip.dinner_with(json!({
        "title": "Lunch",
        "splitMethod": "exact",
        "shares": [
            { "memberId": trip.alice, "value": 2000 },
            { "memberId": trip.carol, "value": 7000 },
        ],
    }));
    lunch["version"] = json!(1);
    let response = send(
        &fakes,
        Method::PUT,
        &trip.path(&dinner),
        Some(lunch.clone()),
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    let changed = json_body(response).await;
    assert_eq!(changed["title"], "Lunch");
    assert_eq!(changed["categoryId"], Value::Null);
    assert_eq!(changed["note"], Value::Null);
    assert_eq!(changed["splitMethod"], "exact");
    assert_eq!(changed["version"], 2);
    let carols = changed["shares"]
        .as_array()
        .unwrap()
        .iter()
        .find(|share| share["memberId"] == trip.carol)
        .unwrap();
    assert_eq!(carols["value"], 7000);
    assert_eq!(carols["amount"], 7000);

    let response = send(&fakes, Method::PUT, &trip.path(&dinner), Some(lunch)).await;
    assert_eq!(
        problem_code(response, StatusCode::CONFLICT).await,
        "version_conflict"
    );
    let path = format!("{}?version=2", trip.path(&dinner));
    let response = send(&fakes, Method::DELETE, &path, None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
    let response = send(&fakes, Method::GET, &trip.path(&dinner), None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn without_a_rate_foreign_currencies_get_the_ecb_rate() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    // Spent on Sunday, 1 November: Friday's rate of 1.1172 dollars per euro.
    let dollars = trip
        .create(
            &fakes,
            trip.dinner_with(json!({
                "amount": 10000,
                "currency": "USD",
                "payers": [{ "memberId": trip.alice, "amount": 10000 }],
            })),
        )
        .await;
    assert_eq!(dollars["exchangeRate"], "0.8950948801");
    assert_eq!(dollars["rateSource"], "ecb");
    assert_eq!(dollars["baseAmount"], 8951);
}

#[tokio::test]
async fn foreign_currencies_take_a_rate_as_a_decimal_string() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let dollars = trip
        .create(
            &fakes,
            trip.dinner_with(json!({
                "amount": 10000,
                "currency": "USD",
                "exchangeRate": "0.92340",
                "payers": [
                    { "memberId": trip.alice, "amount": 6000 },
                    { "memberId": trip.carol, "amount": 4000 },
                ],
            })),
        )
        .await;
    assert_eq!(dollars["exchangeRate"], "0.9234");
    assert_eq!(dollars["rateSource"], "manual");
    assert_eq!(dollars["baseAmount"], 9234);
    // Payers are converted like shares: 6000 → 5540.4, 4000 → 3693.6.
    let mut payers = vec![
        json!({ "memberId": trip.alice, "amount": 6000, "baseAmount": 5540 }),
        json!({ "memberId": trip.carol, "amount": 4000, "baseAmount": 3694 }),
    ];
    payers.sort_by_key(|payer| payer["memberId"].as_str().unwrap().to_owned());
    assert_eq!(dollars["payers"], json!(payers));
    let shares = dollars["shares"].as_array().unwrap();
    assert_eq!(
        shares
            .iter()
            .map(|s| s["amount"].as_i64().unwrap())
            .sum::<i64>(),
        10000
    );
    assert_eq!(
        shares
            .iter()
            .map(|s| s["baseAmount"].as_i64().unwrap())
            .sum::<i64>(),
        9234
    );

    for (changes, code) in [
        (json!({ "currency": "VND" }), "exchange_rate_required"),
        (json!({ "exchangeRate": "1" }), "exchange_rate_not_allowed"),
        (
            json!({ "currency": "USD", "exchangeRate": "1e3" }),
            "invalid_exchange_rate",
        ),
        (
            json!({ "currency": "USD", "exchangeRate": "0.12345678901" }),
            "invalid_exchange_rate",
        ),
        (
            json!({ "currency": "USD", "exchangeRate": "0" }),
            "invalid_exchange_rate",
        ),
    ] {
        let response = send(
            &fakes,
            Method::POST,
            &trip.expenses,
            Some(trip.dinner_with(changes.clone())),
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
async fn invalid_expenses_get_a_code() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let stranger = Uuid::from_u128(999).to_string();
    for (changes, code) in [
        (json!({ "title": " " }), "invalid_title"),
        (json!({ "spentOn": "0000-12-31" }), "invalid_date"),
        (json!({ "amount": 0 }), "invalid_amount"),
        (json!({ "amount": 1_000_000_000_001_i64 }), "invalid_amount"),
        (json!({ "currency": "eur" }), "unknown_currency"),
        (json!({ "note": "a\u{202E}b" }), "invalid_note"),
        (
            json!({ "payers": [{ "memberId": stranger, "amount": 9000 }] }),
            "unknown_member",
        ),
        (json!({ "categoryId": stranger }), "unknown_category"),
        (json!({ "payers": [] }), "invalid_payers"),
        (
            json!({ "payers": [{ "memberId": trip.alice, "amount": 8000 }] }),
            "invalid_payers",
        ),
        (
            json!({ "payers": [
                { "memberId": trip.alice, "amount": 9000 },
                { "memberId": trip.carol, "amount": 0 },
            ] }),
            "invalid_payers",
        ),
        (
            json!({ "payers": [
                { "memberId": trip.alice, "amount": 4500 },
                { "memberId": trip.alice, "amount": 4500 },
            ] }),
            "invalid_payers",
        ),
        (json!({ "shares": [] }), "invalid_split"),
        (
            json!({ "shares": [{ "memberId": trip.alice, "value": 1 }] }),
            "invalid_split",
        ),
        (
            json!({ "shares": [{ "memberId": trip.alice }, { "memberId": trip.alice }] }),
            "invalid_split",
        ),
        (
            json!({ "splitMethod": "shares", "shares": [{ "memberId": trip.alice }] }),
            "invalid_split",
        ),
        (
            json!({ "splitMethod": "shares", "shares": [{ "memberId": trip.alice, "value": -1 }] }),
            "invalid_split",
        ),
        (
            json!({ "splitMethod": "percent", "shares": [
                { "memberId": trip.alice, "value": 5000 },
                { "memberId": trip.carol, "value": 4000 },
            ] }),
            "invalid_split",
        ),
        (
            json!({ "splitMethod": "exact", "shares": [{ "memberId": trip.alice, "value": 100 }] }),
            "invalid_split",
        ),
    ] {
        let response = send(
            &fakes,
            Method::POST,
            &trip.expenses,
            Some(trip.dinner_with(changes.clone())),
        )
        .await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            code,
            "{changes}"
        );
    }
    // Malformed dates and unknown fields are refused while reading the body.
    for changes in [
        json!({ "spentOn": "1.11.2026" }),
        json!({ "splitMethod": "random" }),
        json!({ "payerId": trip.alice }),
    ] {
        let response = send(
            &fakes,
            Method::POST,
            &trip.expenses,
            Some(trip.dinner_with(changes)),
        )
        .await;
        assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
    }
}

#[tokio::test]
async fn lists_expenses_page_by_page() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    for day in ["2026-11-01", "2026-11-03", "2026-11-02"] {
        trip.create(&fakes, trip.dinner_with(json!({ "spentOn": day })))
            .await;
    }
    let response = send(
        &fakes,
        Method::GET,
        &format!("{}?limit=2", trip.expenses),
        None,
    )
    .await;
    assert_eq!(response.status(), StatusCode::OK);
    let page = json_body(response).await;
    let days: Vec<&str> = page["expenses"]
        .as_array()
        .unwrap()
        .iter()
        .map(|expense| expense["spentOn"].as_str().unwrap())
        .collect();
    assert_eq!(days, ["2026-11-03", "2026-11-02"]);
    let cursor = page["nextCursor"].as_str().unwrap();
    assert!(cursor.starts_with("2026-11-02_"), "{cursor}");

    let response = send(
        &fakes,
        Method::GET,
        &format!("{}?limit=2&cursor={cursor}", trip.expenses),
        None,
    )
    .await;
    let page = json_body(response).await;
    assert_eq!(page["expenses"].as_array().unwrap().len(), 1);
    assert_eq!(page["expenses"][0]["spentOn"], "2026-11-01");
    assert_eq!(page["nextCursor"], Value::Null);

    for (query, code) in [
        ("limit=0", "invalid_limit"),
        ("limit=201", "invalid_limit"),
        ("cursor=yesterday", "invalid_cursor"),
        ("cursor=2026-11-02_nope", "invalid_cursor"),
    ] {
        let response = send(
            &fakes,
            Method::GET,
            &format!("{}?{query}", trip.expenses),
            None,
        )
        .await;
        assert_eq!(
            problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
            code
        );
    }
}

#[tokio::test]
async fn strict_groups_let_members_change_only_their_own_expenses() {
    let fakes = Fakes::new();
    let bob = user(2, "Bob");
    let alice = user(1, "Alice");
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
    let alice_member = fakes
        .groups
        .add_user(flat.group.id, &alice, Role::Member)
        .id;
    let bobs = AddExpense::new(
        fakes.groups.clone(),
        fakes.groups.clone(),
        fakes.rates.clone(),
    )
    .execute(
        bob.id,
        flat.group.id,
        None,
        &ExpenseDetails {
            title: ExpenseTitle::parse("Rent").unwrap(),
            category: None,
            spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
            amount: Money::new(100_000, Currency::from_code("EUR").unwrap()),
            rate: None,
            payers: Payers::one(
                bob_member,
                Money::new(100_000, Currency::from_code("EUR").unwrap()),
            )
            .unwrap(),
            split: Split::Equal(vec![bob_member, alice_member]),
            note: None,
        },
    )
    .await
    .unwrap();
    let expenses = format!("/api/v1/groups/{}/expenses", flat.group.id);
    let path = format!("{expenses}/{}", bobs.id);

    let response = send(&fakes, Method::DELETE, &format!("{path}?version=1"), None).await;
    assert_eq!(
        problem_code(response, StatusCode::FORBIDDEN).await,
        "forbidden"
    );
    // Alice may record what Bob paid, and change it afterwards.
    let alice_id = json!(alice_member.as_uuid());
    let bob_id = json!(MemberId::as_uuid(bob_member));
    let groceries = json!({
        "title": "Groceries",
        "spentOn": "2026-11-02",
        "amount": 3000,
        "currency": "EUR",
        "payers": [{ "memberId": bob_id, "amount": 3000 }],
        "splitMethod": "equal",
        "shares": [{ "memberId": alice_id }, { "memberId": bob_id }],
    });
    let response = send(&fakes, Method::POST, &expenses, Some(groceries)).await;
    assert_eq!(response.status(), StatusCode::CREATED);
    let recorded = json_body(response).await;
    assert_eq!(recorded["createdBy"], alice_id);
    let path = format!("{expenses}/{}?version=1", recorded["id"].as_str().unwrap());
    let response = send(&fakes, Method::DELETE, &path, None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);
}

#[tokio::test]
async fn groups_show_removed_members_while_they_are_in_expenses() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    trip.create(&fakes, trip.dinner()).await;
    let carol = format!(
        "{}/members/{}?version=1",
        trip.group,
        trip.carol.as_str().unwrap()
    );
    let response = send(&fakes, Method::DELETE, &carol, None).await;
    assert_eq!(response.status(), StatusCode::NO_CONTENT);

    let response = send(&fakes, Method::GET, &trip.group, None).await;
    let group = json_body(response).await;
    let removed = group["members"]
        .as_array()
        .unwrap()
        .iter()
        .find(|member| member["id"] == trip.carol)
        .unwrap();
    assert_eq!(removed["removed"], true);
    assert_eq!(removed["displayName"], "Carol");
    assert_eq!(removed["version"], 2);

    // New expenses cannot name her.
    let response = send(&fakes, Method::POST, &trip.expenses, Some(trip.dinner())).await;
    assert_eq!(
        problem_code(response, StatusCode::UNPROCESSABLE_ENTITY).await,
        "unknown_member"
    );
}

#[tokio::test]
async fn strangers_find_no_expenses() {
    let fakes = Fakes::new();
    let bob = user(2, "Bob");
    let others = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Others").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &bob,
    );
    let path = format!("/api/v1/groups/{}/expenses", others.group.id);
    let response = send(&fakes, Method::GET, &path, None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
    let response = send(&fakes, Method::GET, &format!("{path}/not-a-uuid"), None).await;
    assert_eq!(response.status(), StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn the_list_of_groups_tells_the_users_own_balance() {
    let fakes = Fakes::new();
    let trip = alices_trip(&fakes).await;
    let response = send(&fakes, Method::POST, &trip.expenses, Some(trip.dinner())).await;
    assert_eq!(response.status(), StatusCode::CREATED);

    let groups = json_body(send(&fakes, Method::GET, "/api/v1/groups", None).await).await;

    // Alice paid 90 € and owes half of it: she gets 45 €.
    assert_eq!(groups[0]["balance"], 4500);
}
