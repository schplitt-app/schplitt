//! HTTP behaviour of a group's activity log, with everything in memory.
//! The fake verifier signs every request with "Bearer good" in as Alice.

mod support;

use application::ports::{NamedMember, NewGroup};
use application::testing::{GROCERIES, user};
use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use chrono::{NaiveDate, TimeZone, Utc};
use domain::{
    ActingAgent, Activity, ActivityEvent, CategorySnapshot, Currency, ExpenseSnapshot, GroupId,
    GroupPermissions, MemberId, Name, Snapshot, SnapshotPayer, SnapshotShare, SplitMethod,
};
use serde_json::{Value, json};
use support::{Fakes, json_body};
use uuid::Uuid;

async fn get(fakes: &Fakes, path: &str) -> (StatusCode, Value) {
    let request = Request::builder()
        .uri(path)
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::empty())
        .unwrap();
    let response = fakes.send(request).await;
    (response.status(), json_body(response).await)
}

fn dinner(amount: i64, payer: MemberId) -> ExpenseSnapshot {
    ExpenseSnapshot {
        title: "Dinner".into(),
        category: Some(GROCERIES),
        spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
        amount,
        currency: "EUR".into(),
        exchange_rate: None,
        base_amount: amount,
        split_method: SplitMethod::Equal,
        note: None,
        payers: vec![SnapshotPayer {
            member: payer,
            amount,
        }],
        shares: vec![SnapshotShare {
            member: payer,
            amount,
            value: None,
        }],
    }
}

/// Alice's group with two activities: a category renamed, then the
/// dinner's amount changed. Returns the group's path and Alice's member.
fn trip(fakes: &Fakes) -> (String, MemberId) {
    let created = fakes.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Trip").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &user(1, "Alice"),
    );
    let group = created.group.id;
    let alice = created.members[0].id;
    let at = Utc.with_ymd_and_hms(2026, 11, 21, 12, 0, 0).unwrap();
    fakes.activities.add(
        group,
        Activity {
            id: 7,
            at,
            actor: Some(alice),
            agent: None,
            event: ActivityEvent::Changed,
            object: Uuid::from_u128(0xca7),
            before: Some(Snapshot::Category(CategorySnapshot {
                name: "Fuel".into(),
            })),
            after: Snapshot::Category(CategorySnapshot {
                name: "Petrol".into(),
            }),
        },
    );
    fakes.activities.add(
        group,
        Activity {
            id: 9,
            at,
            actor: Some(alice),
            agent: Some(ActingAgent::App {
                name: "Claude (claude.ai)".into(),
            }),
            event: ActivityEvent::Changed,
            object: Uuid::from_u128(0xd1),
            before: Some(Snapshot::Expense(dinner(9000, alice))),
            after: Snapshot::Expense(dinner(8000, alice)),
        },
    );
    fakes.activities.name(
        vec![NamedMember {
            id: alice,
            name: "Alice".into(),
            removed: false,
        }],
        vec![],
    );
    (format!("/api/v1/groups/{}", group.as_uuid()), alice)
}

#[tokio::test]
async fn members_read_what_changed_newest_first() {
    let fakes = Fakes::new();
    let (group, alice) = trip(&fakes);
    let (status, page) = get(&fakes, &format!("{group}/activities")).await;
    assert_eq!(status, StatusCode::OK);

    let changed = &page["activities"][0];
    assert_eq!(changed["id"], 9);
    assert_eq!(changed["at"], "2026-11-21T12:00:00Z");
    assert_eq!(changed["actorId"], alice.as_uuid().to_string());
    assert_eq!(
        changed["agent"],
        json!({ "kind": "app", "name": "Claude (claude.ai)" })
    );
    assert_eq!(changed["event"], "changed");
    assert_eq!(changed["objectId"], Uuid::from_u128(0xd1).to_string());
    assert_eq!(changed["changes"], json!(["amount"]));
    assert_eq!(changed["before"]["type"], "expense");
    assert_eq!(changed["before"]["amount"], 9000);
    assert_eq!(changed["after"]["amount"], 8000);
    assert_eq!(changed["after"]["spentOn"], "2026-11-01");
    assert_eq!(changed["after"]["splitMethod"], "equal");
    assert_eq!(
        changed["after"]["categoryId"],
        GROCERIES.as_uuid().to_string()
    );
    assert_eq!(
        changed["after"]["payers"],
        json!([{ "memberId": alice.as_uuid().to_string(), "amount": 8000 }])
    );

    let renamed = &page["activities"][1];
    assert_eq!(
        renamed["after"],
        json!({ "type": "category", "name": "Petrol" })
    );
    assert_eq!(renamed["changes"], json!(["name"]));
    assert_eq!(renamed["agent"], Value::Null);

    assert_eq!(page["nextCursor"], Value::Null);
    assert_eq!(
        page["members"],
        json!([{ "id": alice.as_uuid().to_string(), "displayName": "Alice", "removed": false }])
    );
    assert_eq!(page["categories"], json!([]));
}

#[tokio::test]
async fn pages_go_on_from_the_cursor() {
    let fakes = Fakes::new();
    let (group, _) = trip(&fakes);
    let (_, first) = get(&fakes, &format!("{group}/activities?limit=1")).await;
    assert_eq!(first["activities"].as_array().unwrap().len(), 1);
    assert_eq!(first["nextCursor"], "9");

    let (_, second) = get(&fakes, &format!("{group}/activities?limit=1&cursor=9")).await;
    assert_eq!(second["activities"][0]["id"], 7);
    assert_eq!(second["nextCursor"], Value::Null);
}

#[tokio::test]
async fn refuses_bad_parameters_and_other_groups() {
    let fakes = Fakes::new();
    let (group, _) = trip(&fakes);
    for query in ["limit=0", "limit=201"] {
        let (status, body) = get(&fakes, &format!("{group}/activities?{query}")).await;
        assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
        assert_eq!(body["code"], "invalid_limit");
    }
    let (status, body) = get(&fakes, &format!("{group}/activities?cursor=2026-11-01_x")).await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(body["code"], "invalid_cursor");

    let stranger = GroupId::from_uuid(Uuid::from_u128(0xbad));
    let (status, _) = get(
        &fakes,
        &format!("/api/v1/groups/{}/activities", stranger.as_uuid()),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
}
