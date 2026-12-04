use std::sync::{Arc, Mutex};

use axum::extract::State;
use axum::http::{HeaderMap, StatusCode};
use axum::routing::post;
use axum::{Json, Router};
use domain::{ChangeKind, DeviceId, ExpenseId, GroupId, Notification, PushAddress, Subject};
use serde_json::{Value, json};
use sqlx::types::Uuid;

use super::*;

/// The `Authorization` header and the body of a request.
type Recorded = (Option<String>, Value);

/// The status and body to answer a request of so many notifications with.
type Answer = dyn Fn(usize) -> (StatusCode, Value) + Send + Sync;

/// A gateway that records each request and answers with `answer`.
#[derive(Clone)]
struct FakeGateway {
    requests: Arc<Mutex<Vec<Recorded>>>,
    answer: Arc<Answer>,
}

impl FakeGateway {
    fn new(answer: impl Fn(usize) -> (StatusCode, Value) + Send + Sync + 'static) -> Self {
        Self {
            requests: Arc::default(),
            answer: Arc::new(answer),
        }
    }

    /// Serves under `/push/v1/notifications`; returns the base URL.
    async fn start(&self) -> String {
        async fn notify(
            State(gateway): State<FakeGateway>,
            headers: HeaderMap,
            Json(body): Json<Value>,
        ) -> (StatusCode, Json<Value>) {
            let count = body["notifications"].as_array().unwrap().len();
            let authorization = headers
                .get("authorization")
                .map(|value| value.to_str().unwrap().to_owned());
            gateway.requests.lock().unwrap().push((authorization, body));
            let (status, answer) = (gateway.answer)(count);
            (status, Json(answer))
        }
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let app = Router::new()
            .route("/push/v1/notifications", post(notify))
            .with_state(self.clone());
        tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
        format!("http://{address}/push")
    }

    fn requests(&self) -> Vec<Recorded> {
        self.requests.lock().unwrap().clone()
    }
}

fn sent_to_all(count: usize) -> (StatusCode, Value) {
    (
        StatusCode::OK,
        json!({"results": vec![json!({"status": "sent"}); count]}),
    )
}

fn message(transport: Transport, token: &str) -> PushMessage {
    PushMessage {
        device: DeviceId::from_uuid(Uuid::from_u128(1)),
        address: PushAddress::new(transport, token, None).unwrap(),
        notification: Notification {
            group: GroupId::from_uuid(Uuid::from_u128(2)),
            subject: Subject::Expense(
                ExpenseId::from_uuid(Uuid::from_u128(3)),
                ChangeKind::Changed,
            ),
        },
    }
}

#[tokio::test]
async fn sends_tokens_with_the_payload_and_the_key() {
    let gateway = FakeGateway::new(|_| {
        (
            StatusCode::OK,
            json!({"results": [
                {"status": "sent"},
                {"status": "unreachable"},
                {"status": "failed"},
                {"status": "postponed"},
            ]}),
        )
    });
    let client = GatewayClient::new(&gateway.start().await, Some("k3y".to_owned())).unwrap();
    let messages = [
        message(Transport::Fcm, "fcm-token"),
        message(Transport::Apns, "ABCDEF"),
        message(Transport::ApnsSandbox, "abc"),
        message(Transport::Fcm, "other"),
    ];
    let refs: Vec<&PushMessage> = messages.iter().collect();

    let outcomes = client.send(&refs).await;

    assert_eq!(
        outcomes,
        [
            PushOutcome::Sent,
            PushOutcome::Unreachable,
            PushOutcome::Failed,
            PushOutcome::Failed
        ]
    );
    let requests = gateway.requests();
    assert_eq!(requests.len(), 1);
    let (authorization, body) = &requests[0];
    assert_eq!(authorization.as_deref(), Some("Bearer k3y"));
    let data = json!({
        "type": "expense_changed",
        "groupId": Uuid::from_u128(2).to_string(),
        "expenseId": Uuid::from_u128(3).to_string(),
    });
    assert_eq!(
        body["notifications"][0],
        json!({"transport": "fcm", "token": "fcm-token", "data": data})
    );
    assert_eq!(body["notifications"][1]["transport"], "apns");
    assert_eq!(body["notifications"][1]["token"], "abcdef");
    assert_eq!(body["notifications"][2]["transport"], "apns_sandbox");
}

#[tokio::test]
async fn large_rounds_go_in_batches_without_a_key() {
    let gateway = FakeGateway::new(sent_to_all);
    let client = GatewayClient::new(&format!("{}/", gateway.start().await), None).unwrap();
    let messages = vec![message(Transport::Fcm, "token"); BATCH + 1];
    let refs: Vec<&PushMessage> = messages.iter().collect();

    let outcomes = client.send(&refs).await;

    assert_eq!(outcomes, vec![PushOutcome::Sent; BATCH + 1]);
    // Batches go at the same time, so they may arrive in any order.
    let mut sizes: Vec<(Option<String>, usize)> = gateway
        .requests()
        .into_iter()
        .map(|(key, body)| (key, body["notifications"].as_array().unwrap().len()))
        .collect();
    sizes.sort_unstable();
    assert_eq!(sizes, [(None, 1), (None, BATCH)]);
}

#[tokio::test]
async fn a_refusing_or_confused_gateway_fails_the_batch() {
    let refusing = FakeGateway::new(|_| (StatusCode::TOO_MANY_REQUESTS, json!({})));
    let confused = FakeGateway::new(|count| sent_to_all(count + 1));
    let messages = [message(Transport::Fcm, "a"), message(Transport::Fcm, "b")];
    let refs: Vec<&PushMessage> = messages.iter().collect();
    for gateway in [refusing, confused] {
        let client = GatewayClient::new(&gateway.start().await, None).unwrap();
        assert_eq!(client.send(&refs).await, [PushOutcome::Failed; 2]);
    }
}

#[test]
fn the_path_goes_below_the_gateway_url() {
    let url = |base: &str| GatewayClient::new(base, None).unwrap().url().to_string();
    assert_eq!(
        url("https://push.example"),
        "https://push.example/v1/notifications"
    );
    assert_eq!(
        url("https://example.org/push"),
        "https://example.org/push/v1/notifications"
    );
    assert_eq!(
        url("https://example.org/push/"),
        "https://example.org/push/v1/notifications"
    );
    for invalid in [
        "push.example",
        "ftp://push.example",
        "mailto:push@example",
        "https://user:secret@push.example",
    ] {
        assert!(GatewayClient::new(invalid, None).is_err(), "{invalid}");
    }
}

#[test]
fn debug_hides_the_key() {
    let client = GatewayClient::new("https://push.example", Some("s3cret".to_owned())).unwrap();
    assert!(!format!("{client:?}").contains("s3cret"));
}
