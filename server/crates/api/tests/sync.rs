//! HTTP behaviour of the sync routes, with everything in memory. The fake
//! verifier signs every request with "Bearer good" in as Alice.

mod support;

use std::sync::atomic::Ordering;

use application::ports::NewGroup;
use application::testing::user;
use axum::body::Body;
use axum::http::{Method, Request, Response, StatusCode, header};
use domain::{Currency, GroupPermissions, Name};
use serde_json::{Value, json};
use support::{Fakes, json_body};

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

/// A `UUIDv7` that differs by `n`.
fn id(n: u32) -> String {
    format!("01900000-0000-7000-8000-{n:012x}")
}

/// Alice's group "Trip" in euros; returns its ID and Alice's member.
async fn alices_trip(fakes: &Fakes) -> (String, String) {
    let response = send(
        fakes,
        Method::POST,
        "/api/v1/groups",
        Some(json!({ "name": "Trip", "baseCurrency": "EUR" })),
    )
    .await;
    let trip = json_body(response).await;
    (
        trip["id"].as_str().unwrap().to_owned(),
        trip["me"].as_str().unwrap().to_owned(),
    )
}

async fn push(fakes: &Fakes, mutations: Value) -> Response<Body> {
    send(
        fakes,
        Method::POST,
        "/api/v1/sync/push",
        Some(json!({ "mutations": mutations })),
    )
    .await
}

/// The results of a push that answered 200.
async fn results(response: Response<Body>) -> Vec<Value> {
    assert_eq!(response.status(), StatusCode::OK);
    json_body(response).await["results"]
        .as_array()
        .unwrap()
        .clone()
}

async fn pull(fakes: &Fakes, query: &str) -> Response<Body> {
    send(
        fakes,
        Method::GET,
        &format!("/api/v1/sync/pull?{query}"),
        None,
    )
    .await
}

/// Offline, Alice adds Dave, a category, a dinner in it that Dave shares,
/// and Dave paying her back.
fn outbox(group: &str, alice: &str) -> Value {
    json!([
        {
            "type": "addPlaceholder", "id": id(1), "groupId": group,
            "memberId": id(100), "member": { "displayName": "Dave" },
        },
        {
            "type": "addCategory", "id": id(2), "groupId": group,
            "categoryId": id(101), "category": { "name": "Ski pass" },
        },
        {
            "type": "createExpense", "id": id(3), "groupId": group, "expenseId": id(102),
            "expense": {
                "title": "Dinner", "categoryId": id(101), "spentOn": "2026-11-01",
                "amount": 9000, "currency": "EUR", "payers": [{ "memberId": alice, "amount": 9000 }],
                "splitMethod": "equal",
                "shares": [{ "memberId": alice }, { "memberId": id(100) }],
            },
        },
        {
            "type": "createPayment", "id": id(4), "groupId": group, "paymentId": id(103),
            "payment": {
                "fromMemberId": id(100), "toMemberId": alice, "amount": 4500,
                "currency": "EUR", "paidOn": "2026-11-02",
            },
        },
    ])
}

#[tokio::test]
async fn an_outbox_is_applied_with_the_ids_the_client_chose() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    let results = results(push(&fakes, outbox(&group, &alice)).await).await;
    assert_eq!(results.len(), 4);
    for (n, result) in (1..).zip(&results) {
        assert_eq!(result, &json!({ "id": id(n), "outcome": "applied" }));
    }

    let response = pull(&fakes, &format!("group={group}")).await;
    assert_eq!(response.status(), StatusCode::OK);
    let pulled = json_body(response).await;
    assert_eq!(pulled["complete"], true);
    assert_eq!(pulled["cursor"], "1");
    assert_eq!(pulled["group"]["id"], group.as_str());
    assert_eq!(pulled["group"]["me"], alice.as_str());
    assert_eq!(pulled["group"]["members"].as_array().unwrap().len(), 2);
    let categories = pulled["categories"].as_array().unwrap();
    assert_eq!(categories.last().unwrap()["id"], id(101));
    assert_eq!(pulled["expenses"][0]["id"], id(102));
    assert_eq!(pulled["expenses"][0]["categoryId"], id(101));
    assert_eq!(pulled["payments"][0]["id"], id(103));
    assert_eq!(pulled["deletedExpenseIds"], json!([]));
    assert_eq!(pulled["deletedPaymentIds"], json!([]));
}

#[tokio::test]
async fn an_outbox_sent_again_changes_nothing() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    results(push(&fakes, outbox(&group, &alice)).await).await;
    let again = results(push(&fakes, outbox(&group, &alice)).await).await;
    assert!(again.iter().all(|result| result["outcome"] == "applied"));

    let pulled = json_body(pull(&fakes, &format!("group={group}")).await).await;
    assert_eq!(pulled["group"]["members"].as_array().unwrap().len(), 2);
    assert_eq!(pulled["expenses"].as_array().unwrap().len(), 1);
    assert_eq!(pulled["payments"].as_array().unwrap().len(), 1);
}

#[tokio::test]
async fn each_failed_mutation_says_why_and_the_others_apply() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    let elsewhere = fakes
        .groups
        .seed(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Flat").unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions: GroupPermissions::default(),
            },
            &user(2, "Bob"),
        )
        .group
        .id;
    results(push(&fakes, outbox(&group, &alice)).await).await;

    let results = results(
        push(
            &fakes,
            json!([
                {
                    "type": "deleteExpense", "id": id(10), "groupId": group,
                    "expenseId": id(102), "version": 2,
                },
                {
                    "type": "renameCategory", "id": id(11), "groupId": group,
                    "categoryId": id(101), "category": { "version": 1, "name": " " },
                },
                {
                    "type": "addPlaceholder", "id": id(12), "groupId": group,
                    "memberId": "6f9619ff-8b86-4011-b42d-00cf4fc964ff",
                    "member": { "displayName": "Erin" },
                },
                {
                    "type": "addCategory", "id": id(13), "groupId": elsewhere.to_string(),
                    "categoryId": id(104), "category": { "name": "Fuel" },
                },
                {
                    "type": "deletePayment", "id": id(14), "groupId": group,
                    "paymentId": id(103), "version": 1,
                },
            ]),
        )
        .await,
    )
    .await;
    let failed: Vec<(Value, Value)> = results
        .iter()
        .map(|result| {
            (
                result["problem"]["status"].clone(),
                result["problem"]["code"].clone(),
            )
        })
        .collect();
    assert_eq!(
        failed,
        [
            (json!(409), json!("version_conflict")),
            (json!(422), json!("invalid_name")),
            (json!(422), json!("invalid_id")),
            (json!(404), Value::Null),
            (Value::Null, Value::Null),
        ]
    );
    assert!(
        results[..4]
            .iter()
            .all(|result| result["outcome"] == "failed")
    );
    assert_eq!(results[4], json!({ "id": id(14), "outcome": "applied" }));
}

#[tokio::test]
async fn a_later_pull_names_what_was_deleted() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    results(push(&fakes, outbox(&group, &alice)).await).await;
    let first = json_body(pull(&fakes, &format!("group={group}")).await).await;
    results(
        push(
            &fakes,
            json!([{
                "type": "deleteExpense", "id": id(10), "groupId": group,
                "expenseId": id(102), "version": 1,
            }]),
        )
        .await,
    )
    .await;

    let cursor = first["cursor"].as_str().unwrap();
    let next = json_body(pull(&fakes, &format!("group={group}&since={cursor}")).await).await;
    assert_eq!(next["complete"], false);
    assert_eq!(next["deletedExpenseIds"], json!([id(102)]));
}

#[tokio::test]
async fn pulls_need_a_group_of_the_user_and_a_cursor_from_a_pull() {
    let fakes = Fakes::new();
    let (group, _) = alices_trip(&fakes).await;
    let unknown = pull(&fakes, &format!("group={}", id(999))).await;
    assert_eq!(unknown.status(), StatusCode::NOT_FOUND);
    let invalid = pull(&fakes, &format!("group={group}&since=soon")).await;
    assert_eq!(invalid.status(), StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(json_body(invalid).await["code"], "invalid_cursor");
    let missing = pull(&fakes, "").await;
    assert_eq!(missing.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn a_push_carries_1_to_100_mutations() {
    let fakes = Fakes::new();
    let (group, _) = alices_trip(&fakes).await;
    let empty = push(&fakes, json!([])).await;
    assert_eq!(empty.status(), StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(json_body(empty).await["code"], "no_mutations");
    let deletion = |n: u32| {
        json!({
            "type": "deleteCategory", "id": id(n), "groupId": group,
            "categoryId": id(500), "version": 1,
        })
    };
    let many = push(&fakes, (0..101).map(deletion).collect()).await;
    assert_eq!(many.status(), StatusCode::UNPROCESSABLE_ENTITY);
    let most = push(&fakes, (0..100).map(deletion).collect()).await;
    assert_eq!(results(most).await.len(), 100);
}

#[tokio::test]
async fn mutations_that_do_not_fit_the_schema_fail_alone() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    let mut mutations = outbox(&group, &alice);
    let list = mutations.as_array_mut().unwrap();
    // A type this server does not know, an amount that is not a number,
    // and a field the envelope does not have.
    list.insert(
        0,
        json!({ "type": "deleteGroup", "id": id(10), "groupId": group, "version": 1 }),
    );
    list[3]["expense"]["amount"] = json!("90.00");
    list[4]["version"] = json!(1);

    let results = results(push(&fakes, mutations).await).await;
    let outcomes: Vec<(&str, &str)> = results
        .iter()
        .map(|result| {
            (
                result["outcome"].as_str().unwrap(),
                result["problem"]["code"].as_str().unwrap_or(""),
            )
        })
        .collect();
    assert_eq!(
        outcomes,
        [
            ("failed", "invalid_mutation"),
            ("applied", ""),
            ("applied", ""),
            ("failed", "invalid_mutation"),
            ("failed", "invalid_mutation"),
        ]
    );
}

#[tokio::test]
async fn a_push_with_a_mutation_without_id_is_refused() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    let mut mutations = outbox(&group, &alice);
    mutations[2]["id"] = json!("tomorrow");
    let response = push(&fakes, mutations).await;
    assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(json_body(response).await["code"], "invalid_mutation");
    // Nothing was applied.
    let pulled = json_body(pull(&fakes, &format!("group={group}")).await).await;
    assert_eq!(pulled["group"]["members"].as_array().unwrap().len(), 1);
}

#[tokio::test]
async fn a_storage_failure_stops_the_push() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    fakes.processed.broken.store(true, Ordering::SeqCst);
    let response = push(&fakes, outbox(&group, &alice)).await;
    assert_eq!(response.status(), StatusCode::INTERNAL_SERVER_ERROR);
    fakes.processed.broken.store(false, Ordering::SeqCst);

    // The placeholder was added before the failure; sent again, it counts
    // as applied and nothing is added twice.
    let again = results(push(&fakes, outbox(&group, &alice)).await).await;
    assert!(again.iter().all(|result| result["outcome"] == "applied"));
    let pulled = json_body(pull(&fakes, &format!("group={group}")).await).await;
    assert_eq!(pulled["group"]["members"].as_array().unwrap().len(), 2);
}

#[tokio::test]
async fn a_complete_pull_comes_in_pages_when_asked() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    let mut mutations = Vec::new();
    for n in 0..3 {
        mutations.push(json!({
            "type": "createExpense", "id": id(10 + n), "groupId": group, "expenseId": id(200 + n),
            "expense": {
                "title": "Dinner", "spentOn": "2026-11-01", "amount": 9000, "currency": "EUR",
                "payers": [{ "memberId": alice, "amount": 9000 }], "splitMethod": "equal",
                "shares": [{ "memberId": alice }],
            },
        }));
    }
    results(push(&fakes, Value::Array(mutations)).await).await;

    let first = json_body(pull(&fakes, &format!("group={group}&limit=2")).await).await;
    assert_eq!(first["expenses"].as_array().unwrap().len(), 2);
    assert_eq!(first["complete"], true);
    let token = first["nextPage"].as_str().unwrap();
    let second =
        json_body(pull(&fakes, &format!("group={group}&limit=2&page={token}")).await).await;
    assert_eq!(
        second["expenses"],
        json!([first_of(&fakes, &group, 2).await])
    );
    assert_eq!(second.get("nextPage"), None);
    assert_eq!(second["cursor"], first["cursor"]);
    // Without a limit, it comes whole and has no `nextPage`.
    let whole = json_body(pull(&fakes, &format!("group={group}")).await).await;
    assert_eq!(whole["expenses"].as_array().unwrap().len(), 3);
    assert_eq!(whole.get("nextPage"), None);
}

/// The `n`th expense of a whole pull, counted from 0.
async fn first_of(fakes: &Fakes, group: &str, n: usize) -> Value {
    json_body(pull(fakes, &format!("group={group}")).await).await["expenses"][n].clone()
}

#[tokio::test]
async fn pages_need_a_limit_and_a_token_from_a_pull() {
    let fakes = Fakes::new();
    let (group, _) = alices_trip(&fakes).await;
    let token = format!("1~-~.~{}", id(3));
    for query in [
        format!("group={group}&limit=0"),
        format!("group={group}&limit=1001"),
    ] {
        let response = pull(&fakes, &query).await;
        assert_eq!(
            response.status(),
            StatusCode::UNPROCESSABLE_ENTITY,
            "{query}"
        );
        assert_eq!(json_body(response).await["code"], "invalid_limit");
    }
    for query in [
        format!("group={group}&page={token}"),
        format!("group={group}&limit=2&since=1&page={token}"),
        format!("group={group}&limit=2&page=1~-~."),
        format!("group={group}&limit=2&page=x~-~.~-"),
        format!("group={group}&limit=2&page=1~-~.~nope"),
    ] {
        let response = pull(&fakes, &query).await;
        assert_eq!(
            response.status(),
            StatusCode::UNPROCESSABLE_ENTITY,
            "{query}"
        );
        assert_eq!(json_body(response).await["code"], "invalid_page", "{query}");
    }
    let fine = pull(&fakes, &format!("group={group}&limit=2&page={token}")).await;
    assert_eq!(fine.status(), StatusCode::OK);
}

#[tokio::test]
async fn a_push_removes_a_member_as_the_upload_of_a_local_group_needs() {
    let fakes = Fakes::new();
    let (group, alice) = alices_trip(&fakes).await;
    results(push(&fakes, outbox(&group, &alice)).await).await;
    // Dave paid back his half of the dinner, so he is settled.
    let removed = results(
        push(
            &fakes,
            json!([{
                "type": "removeMember", "id": id(20), "groupId": group,
                "memberId": id(100), "version": 1,
            }]),
        )
        .await,
    )
    .await;
    assert_eq!(removed, [json!({ "id": id(20), "outcome": "applied" })]);

    let pulled = json_body(pull(&fakes, &format!("group={group}")).await).await;
    // He stays in the group's members, marked removed, as entries name him.
    let dave = pulled["group"]["members"]
        .as_array()
        .unwrap()
        .iter()
        .find(|member| member["id"] == id(100))
        .unwrap();
    assert_eq!(dave["removed"], true);
    // His expense and payment stay.
    assert_eq!(pulled["expenses"].as_array().unwrap().len(), 1);
    assert_eq!(pulled["payments"].as_array().unwrap().len(), 1);

    let again = results(
        push(
            &fakes,
            json!([{
                "type": "removeMember", "id": id(21), "groupId": group,
                "memberId": id(100), "version": 1,
            }]),
        )
        .await,
    )
    .await;
    assert_eq!(again[0]["outcome"], "failed");
}

/// Offline, Alice deletes a built-in category, restores it and deletes it
/// again, and restores another that was never deleted.
#[tokio::test]
async fn built_in_categories_are_deleted_and_restored_offline() {
    let fakes = Fakes::new();
    let (group, _) = alices_trip(&fakes).await;
    let groceries = "00000000-0000-7000-8000-000000000001";
    let other = "00000000-0000-7000-8000-00000000000c";
    let delete = |n| {
        json!({
            "type": "deleteCategory", "id": id(n), "groupId": group,
            "categoryId": groceries, "version": 1,
        })
    };
    let restore = |n, category: &str| {
        json!({
            "type": "restoreCategory", "id": id(n), "groupId": group, "categoryId": category,
        })
    };
    let outbox = json!([
        delete(1),
        restore(2, groceries),
        delete(3),
        restore(4, other)
    ]);
    let results = results(push(&fakes, outbox).await).await;
    assert!(results.iter().all(|result| result["outcome"] == "applied"));

    let pulled = json_body(pull(&fakes, &format!("group={group}")).await).await;
    assert_eq!(pulled["group"]["builtInCategoriesDeletable"], true);
    let categories = pulled["categories"].as_array().unwrap();
    assert_eq!(categories.len(), 1);
    assert_eq!(categories[0]["id"], other);
}
