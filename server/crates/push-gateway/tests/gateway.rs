//! The gateway end to end, with fakes of Google's and Apple's push
//! services on local ports.

use std::net::SocketAddr;
use std::num::NonZeroU32;
use std::sync::{Arc, Mutex, OnceLock};

use axum::body::{Body, Bytes};
use axum::extract::{ConnectInfo, Path, State};
use axum::http::{HeaderMap, Request, StatusCode, Version, header};
use axum::response::{IntoResponse, Response};
use axum::routing::post;
use axum::{Json, Router};
use base64::Engine;
use base64::engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD};
use push_gateway::apns_client::{ApnsClient, ApnsConfig};
use push_gateway::client_address::ClientAddress;
use push_gateway::fcm_client::FcmClient;
use push_gateway::gateway_router::{GatewayState, router};
use push_gateway::push_dispatcher::PushDispatcher;
use push_gateway::sender_limits::{PerMinute, SenderLimits};
use push_gateway::server_keys::{ServerKeys, new_key};
use ring::rand::SystemRandom;
use ring::signature::{ECDSA_P256_SHA256_FIXED_SIGNING, EcdsaKeyPair};
use rsa::pkcs8::{EncodePrivateKey, LineEnding};
use serde_json::{Value, json};
use tower::ServiceExt;

/// One request to a fake: headers, body, HTTP version and the path's
/// variable part.
type Received = (HeaderMap, Value, Version, String);

/// What a fake received, per request.
#[derive(Clone, Default)]
struct Recorded(Arc<Mutex<Vec<Received>>>);

impl Recorded {
    fn push(&self, headers: HeaderMap, body: Value, version: Version, path: String) {
        self.0.lock().unwrap().push((headers, body, version, path));
    }

    fn all(&self) -> Vec<Received> {
        self.0.lock().unwrap().clone()
    }
}

async fn serve(app: Router) -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    format!("http://{address}")
}

/// Google: the token endpoint and FCM. The token `gone` is unregistered.
async fn fake_google(tokens: Recorded, messages: Recorded) -> String {
    async fn token(State((tokens, _)): State<(Recorded, Recorded)>, body: String) -> Json<Value> {
        let form: Value = url_form(&body);
        tokens.push(HeaderMap::new(), form, Version::HTTP_11, String::new());
        Json(json!({"access_token": "ya29.test", "expires_in": 3600, "token_type": "Bearer"}))
    }
    async fn send(
        State((_, messages)): State<(Recorded, Recorded)>,
        Path(project): Path<String>,
        headers: HeaderMap,
        Json(body): Json<Value>,
    ) -> Response {
        let gone = body["message"]["token"] == "gone";
        messages.push(headers, body, Version::HTTP_11, project);
        if gone {
            let error = json!({"error": {"code": 404, "status": "NOT_FOUND", "details": [
                {"@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError",
                 "errorCode": "UNREGISTERED"}
            ]}});
            return (StatusCode::NOT_FOUND, Json(error)).into_response();
        }
        Json(json!({"name": "projects/demo/messages/1"})).into_response()
    }
    let app = Router::new()
        .route("/token", post(token))
        .route("/v1/projects/{project}/messages:send", post(send))
        .with_state((tokens, messages));
    serve(app).await
}

fn url_form(body: &str) -> Value {
    let pairs: serde_json::Map<String, Value> = url::form_urlencoded::parse(body.as_bytes())
        .map(|(key, value)| (key.into_owned(), Value::String(value.into_owned())))
        .collect();
    Value::Object(pairs)
}

/// Apple: the token `dead` belongs to a removed app.
async fn fake_apple(messages: Recorded) -> String {
    async fn send(
        State(messages): State<Recorded>,
        Path(token): Path<String>,
        request: Request<Body>,
    ) -> Response {
        let (parts, body) = request.into_parts();
        let body: Bytes = axum::body::to_bytes(body, 4096).await.unwrap();
        let body: Value = serde_json::from_slice(&body).unwrap();
        messages.push(parts.headers, body, parts.version, token.clone());
        if token == "dead" {
            return (StatusCode::GONE, Json(json!({"reason": "Unregistered"}))).into_response();
        }
        StatusCode::OK.into_response()
    }
    let app = Router::new()
        .route("/3/device/{token}", post(send))
        .with_state(messages);
    serve(app).await
}

fn pem(der: &[u8]) -> String {
    format!(
        "-----BEGIN PRIVATE KEY-----\n{}\n-----END PRIVATE KEY-----\n",
        STANDARD.encode(der)
    )
}

/// One RSA key for all tests: generating one takes a moment.
fn rsa_pem() -> &'static str {
    static PEM: OnceLock<String> = OnceLock::new();
    PEM.get_or_init(|| {
        let key = rsa::PrivateKey::new(&mut getrandom::SysRng, 2048).unwrap();
        key.to_pkcs8_pem(LineEnding::LF).unwrap().to_string()
    })
}

fn p8_pem() -> String {
    let document =
        EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &SystemRandom::new())
            .unwrap();
    pem(document.as_ref())
}

fn claims(jwt: &str) -> (Value, Value) {
    let mut parts = jwt.split('.');
    let header = URL_SAFE_NO_PAD.decode(parts.next().unwrap()).unwrap();
    let claims = URL_SAFE_NO_PAD.decode(parts.next().unwrap()).unwrap();
    (
        serde_json::from_slice(&header).unwrap(),
        serde_json::from_slice(&claims).unwrap(),
    )
}

struct Gateway {
    app: Router,
    key: String,
    google_tokens: Recorded,
    google_messages: Recorded,
    apple: Recorded,
    apple_sandbox: Recorded,
    google_url: String,
}

struct Options {
    apns: bool,
    allow_anonymous: bool,
    anonymous_per_minute: u32,
}

impl Default for Options {
    fn default() -> Self {
        Self {
            apns: true,
            allow_anonymous: false,
            anonymous_per_minute: 30,
        }
    }
}

async fn gateway(options: Options) -> Gateway {
    push_gateway::install_crypto_provider();
    let (google_tokens, google_messages) = (Recorded::default(), Recorded::default());
    let google_url = fake_google(google_tokens.clone(), google_messages.clone()).await;
    let account = json!({
        "type": "service_account",
        "project_id": "demo",
        "private_key": rsa_pem(),
        "client_email": "gateway@demo.iam.gserviceaccount.com",
        "token_uri": format!("{google_url}/token"),
    });
    let fcm =
        FcmClient::with_url(&account.to_string(), reqwest::Client::new(), &google_url).unwrap();
    let (apple, apple_sandbox) = (Recorded::default(), Recorded::default());
    let apns = if options.apns {
        let production = fake_apple(apple.clone()).await;
        let sandbox = fake_apple(apple_sandbox.clone()).await;
        // Plain HTTP/2 without TLS, as the fakes speak it.
        let http2 = reqwest::Client::builder()
            .http2_prior_knowledge()
            .build()
            .unwrap();
        let config = ApnsConfig {
            key_pem: p8_pem(),
            key_id: "KEY1234567".to_owned(),
            team_id: "TEAM123456".to_owned(),
            topic: "de.schepel.schplitt".to_owned(),
        };
        Some(ApnsClient::with_urls(config, http2, &production, &sandbox).unwrap())
    } else {
        None
    };
    let (key, line) = new_key("home").unwrap();
    let app = router(GatewayState {
        dispatcher: Arc::new(PushDispatcher::new(Some(fcm), apns)),
        keys: Arc::new(ServerKeys::parse(&line).unwrap()),
        allow_anonymous: options.allow_anonymous,
        limits: Arc::new(SenderLimits::new(PerMinute {
            servers: NonZeroU32::new(300).unwrap(),
            anonymous: NonZeroU32::new(options.anonymous_per_minute).unwrap(),
        })),
        client_address: ClientAddress::Peer,
    });
    Gateway {
        app,
        key,
        google_tokens,
        google_messages,
        apple,
        apple_sandbox,
        google_url,
    }
}

impl Gateway {
    async fn post(&self, key: Option<&str>, body: &Value) -> (StatusCode, HeaderMap, Value) {
        let mut request =
            Request::post("/v1/notifications").header(header::CONTENT_TYPE, "application/json");
        if let Some(key) = key {
            request = request.header(header::AUTHORIZATION, format!("Bearer {key}"));
        }
        let mut request = request.body(Body::from(body.to_string())).unwrap();
        request.extensions_mut().insert(ConnectInfo(
            "203.0.113.7:5000".parse::<SocketAddr>().unwrap(),
        ));
        let response = self.app.clone().oneshot(request).await.unwrap();
        let status = response.status();
        let headers = response.headers().clone();
        let body = axum::body::to_bytes(response.into_body(), 1 << 20)
            .await
            .unwrap();
        let body = serde_json::from_slice(&body).unwrap_or(Value::Null);
        (status, headers, body)
    }
}

fn notification(transport: &str, token: &str) -> Value {
    json!({
        "transport": transport,
        "token": token,
        "data": {"type": "expense_created", "groupId": "g-1", "expenseId": "e-1"},
    })
}

fn statuses(body: &Value) -> Vec<&str> {
    body["results"]
        .as_array()
        .unwrap()
        .iter()
        .map(|result| result["status"].as_str().unwrap())
        .collect()
}

#[tokio::test]
async fn delivers_to_fcm_and_apns_with_their_credentials() {
    let gateway = gateway(Options::default()).await;
    let body = json!({"notifications": [
        notification("fcm", "android-1"),
        notification("fcm", "gone"),
        notification("apns", "abcdef01"),
        notification("apns_sandbox", "0123abcd"),
        notification("apns", "dead"),
        notification("fcm", "android-2"),
    ]});
    let (status, _, response) = gateway.post(Some(&gateway.key), &body).await;

    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        statuses(&response),
        ["sent", "unreachable", "sent", "sent", "unreachable", "sent"]
    );

    // Google: one access token for all messages, from a signed assertion.
    let tokens = gateway.google_tokens.all();
    assert_eq!(tokens.len(), 1);
    let form = &tokens[0].1;
    assert_eq!(
        form["grant_type"],
        "urn:ietf:params:oauth:grant-type:jwt-bearer"
    );
    let (header, assertion) = claims(form["assertion"].as_str().unwrap());
    assert_eq!(header["alg"], "RS256");
    assert_eq!(assertion["iss"], "gateway@demo.iam.gserviceaccount.com");
    assert_eq!(
        assertion["scope"],
        "https://www.googleapis.com/auth/firebase.messaging"
    );
    assert_eq!(assertion["aud"], format!("{}/token", gateway.google_url));
    let messages = gateway.google_messages.all();
    assert_eq!(messages.len(), 3);
    let (headers, message, _, project) = messages
        .iter()
        .find(|(_, body, _, _)| body["message"]["token"] == "android-1")
        .unwrap();
    assert_eq!(project, "demo");
    assert_eq!(headers[header::AUTHORIZATION], "Bearer ya29.test");
    assert_eq!(
        message["message"],
        json!({
            "token": "android-1",
            "data": {"type": "expense_created", "groupId": "g-1", "expenseId": "e-1"},
            "android": {"priority": "HIGH", "ttl": "86400s"},
        })
    );

    // Apple: HTTP/2, the app's topic, an alert, and a provider token.
    let production = gateway.apple.all();
    assert_eq!(production.len(), 2);
    let (headers, payload, version, _) = production
        .iter()
        .find(|(_, _, _, token)| token == "abcdef01")
        .unwrap();
    assert_eq!(*version, Version::HTTP_2);
    assert_eq!(headers["apns-topic"], "de.schepel.schplitt");
    assert_eq!(headers["apns-push-type"], "alert");
    assert_eq!(headers["apns-priority"], "10");
    let jwt = headers[header::AUTHORIZATION]
        .to_str()
        .unwrap()
        .strip_prefix("Bearer ")
        .unwrap();
    let (header, provider) = claims(jwt);
    assert_eq!(header["alg"], "ES256");
    assert_eq!(header["kid"], "KEY1234567");
    assert_eq!(provider["iss"], "TEAM123456");
    assert_eq!(payload["aps"]["alert"]["loc-key"], "push.expense_created");
    assert_eq!(payload["aps"]["thread-id"], "g-1");
    assert_eq!(payload["expenseId"], "e-1");
    let sandbox = gateway.apple_sandbox.all();
    assert_eq!(sandbox.len(), 1);
    assert_eq!(sandbox[0].3, "0123abcd");
}

#[tokio::test]
async fn servers_need_a_key_unless_the_gateway_is_open() {
    let closed = gateway(Options::default()).await;
    let body = json!({"notifications": [notification("fcm", "android-1")]});
    let (status, headers, problem) = closed.post(None, &body).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(headers[header::CONTENT_TYPE], "application/problem+json");
    assert_eq!(problem["code"], "unauthorized");

    let open = gateway(Options {
        allow_anonymous: true,
        ..Options::default()
    })
    .await;
    assert_eq!(open.post(None, &body).await.0, StatusCode::OK);
    // A wrong key is refused even then.
    assert_eq!(
        open.post(Some("wrong"), &body).await.0,
        StatusCode::UNAUTHORIZED
    );
    assert_eq!(open.post(Some(&open.key), &body).await.0, StatusCode::OK);
}

#[tokio::test]
async fn the_bearer_scheme_may_be_written_in_any_case() {
    let gateway = gateway(Options::default()).await;
    let body = json!({"notifications": [notification("fcm", "android-1")]});
    let mut request = Request::post("/v1/notifications")
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("bearer {}", gateway.key))
        .body(Body::from(body.to_string()))
        .unwrap();
    request.extensions_mut().insert(ConnectInfo(
        "203.0.113.7:5000".parse::<SocketAddr>().unwrap(),
    ));
    let response = gateway.app.clone().oneshot(request).await.unwrap();
    assert_eq!(response.status(), StatusCode::OK);
}

#[tokio::test]
async fn senders_over_their_limit_are_held_back() {
    // Two a minute, bursts of four.
    let gateway = gateway(Options {
        allow_anonymous: true,
        anonymous_per_minute: 2,
        ..Options::default()
    })
    .await;
    let six: Vec<Value> = (0..6)
        .map(|n| notification("fcm", &format!("t{n}")))
        .collect();

    let (status, _, response) = gateway.post(None, &json!({"notifications": six})).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        statuses(&response),
        [
            "sent",
            "sent",
            "sent",
            "sent",
            "rate_limited",
            "rate_limited"
        ]
    );

    let one = json!({"notifications": [notification("fcm", "t")]});
    let (status, headers, problem) = gateway.post(None, &one).await;
    assert_eq!(status, StatusCode::TOO_MANY_REQUESTS);
    assert_eq!(headers[header::RETRY_AFTER], "60");
    assert_eq!(problem["code"], "rate_limited");
    // Servers with a key have their own allowance.
    assert_eq!(
        gateway.post(Some(&gateway.key), &one).await.0,
        StatusCode::OK
    );
}

#[tokio::test]
async fn malformed_and_invalid_requests_are_refused() {
    let gateway = gateway(Options::default()).await;
    let key = Some(gateway.key.as_str());
    let (status, _, problem) = gateway.post(key, &json!({"notes": []})).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "malformed_request");

    let many: Vec<Value> = (0..101).map(|_| notification("fcm", "t")).collect();
    let (status, _, problem) = gateway.post(key, &json!({"notifications": many})).await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(problem["code"], "invalid_request");
    assert_eq!(gateway.google_messages.all().len(), 0);
}

#[tokio::test]
async fn transports_without_credentials_fail() {
    let gateway = gateway(Options {
        apns: false,
        ..Options::default()
    })
    .await;
    let body = json!({"notifications": [
        notification("apns", "abcdef01"),
        notification("fcm", "android-1"),
    ]});
    let (_, _, response) = gateway.post(Some(&gateway.key), &body).await;
    assert_eq!(statuses(&response), ["failed", "sent"]);
}

#[tokio::test]
async fn undeliverable_notifications_use_no_allowance() {
    // Two a minute, bursts of four; APNs is not set up.
    let gateway = gateway(Options {
        apns: false,
        allow_anonymous: true,
        anonymous_per_minute: 2,
    })
    .await;
    let mut notifications: Vec<Value> = (0..10).map(|_| notification("apns", "abcdef01")).collect();
    notifications.push(notification("fcm", "android-1"));

    let (status, _, response) = gateway
        .post(None, &json!({"notifications": notifications}))
        .await;

    assert_eq!(status, StatusCode::OK);
    assert_eq!(statuses(&response)[10], "sent");
    let only_apns = json!({"notifications": [notification("apns", "abcdef01")]});
    let (status, _, response) = gateway.post(None, &only_apns).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(statuses(&response), ["failed"]);
}

#[tokio::test]
async fn reports_its_health() {
    let gateway = gateway(Options::default()).await;
    let response = gateway
        .app
        .clone()
        .oneshot(Request::get("/healthz").body(Body::empty()).unwrap())
        .await
        .unwrap();
    assert_eq!(response.status(), StatusCode::OK);
}
