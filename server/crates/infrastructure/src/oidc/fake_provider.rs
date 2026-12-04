//! Test helpers: RSA keys and a fake OIDC provider whose JWKS and token
//! endpoint tests can change, take down and inspect.

use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{Arc, LazyLock, Mutex};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::extract::State;
use axum::http::{HeaderMap, StatusCode, header};
use axum::response::IntoResponse;
use axum::routing::{get, post};
use axum::{Form, Json, Router};
use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use jsonwebtoken::{Algorithm, EncodingKey, Header, encode};
use rsa::pkcs1::EncodeRsaPrivateKey;
use rsa::traits::PublicKeyParts;
use rsa::{PrivateKey, PublicKey};
use serde_json::{Value, json};

use super::{JwksTokenVerifier, OidcConfig, OidcIdentityProvider, WebClientConfig};

pub(super) struct TestKey {
    pub(super) kid: &'static str,
    pub(super) private: EncodingKey,
    pub(super) public: PublicKey,
}

impl TestKey {
    pub(super) fn generate(kid: &'static str) -> Self {
        let key = PrivateKey::new(&mut getrandom::SysRng, 2048).unwrap();
        Self {
            kid,
            private: EncodingKey::from_rsa_der(key.to_pkcs1_der().unwrap().as_bytes()),
            public: key.to_public_key(),
        }
    }

    pub(super) fn jwk(&self) -> Value {
        json!({
            "kty": "RSA",
            "kid": self.kid,
            "use": "sig",
            "alg": "RS256",
            "n": URL_SAFE_NO_PAD.encode(self.public.n().to_be_bytes_trimmed_vartime()),
            "e": URL_SAFE_NO_PAD.encode(self.public.e().to_be_bytes_trimmed_vartime()),
        })
    }

    pub(super) fn sign(&self, claims: &Value) -> String {
        let mut header = Header::new(Algorithm::RS256);
        header.kid = Some(self.kid.to_owned());
        encode(&header, claims, &self.private).unwrap()
    }
}

/// A fixed key of another type than RSA, only for tests: P-256 for ES256
/// or Ed25519 for `EdDSA`.
pub(super) struct OtherKey {
    pub(super) kid: &'static str,
    pub(super) algorithm: Algorithm,
    pub(super) jwk: fn() -> Value,
    pub(super) private_pem: &'static str,
}

impl OtherKey {
    pub(super) fn sign(&self, claims: &Value) -> String {
        // PKCS #8 DER is the PEM's body.
        let body: String = self
            .private_pem
            .lines()
            .filter(|line| !line.starts_with("-----"))
            .collect();
        let der = base64::engine::general_purpose::STANDARD
            .decode(body)
            .unwrap();
        let private = match self.algorithm {
            Algorithm::EdDSA => EncodingKey::from_ed_der(&der),
            _ => EncodingKey::from_ec_der(&der),
        };
        let mut header = Header::new(self.algorithm);
        header.kid = Some(self.kid.to_owned());
        encode(&header, claims, &private).unwrap()
    }
}

pub(super) const EC_KEY: OtherKey = OtherKey {
    kid: "ec",
    algorithm: Algorithm::ES256,
    jwk: || {
        json!({
            "kty": "EC", "kid": "ec", "use": "sig", "crv": "P-256",
            "x": "g1wW0HP3gRmNnK6thr1X6MqVGuPOYNDYWjxJhQygoVA",
            "y": "mXlKa3YMqaBM45QYGDXLgnhFYx3MYAQ9fYpv14ESV9A",
        })
    },
    private_pem: "-----BEGIN PRIVATE KEY-----
MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgzlTZtxhhU/PbHd++
xkDTERmiFtAygOOLOjMuk4eg+luhRANCAASDXBbQc/eBGY2crq2GvVfoypUa485g
0NhaPEmFDKChUJl5Smt2DKmgTOOUGBg1y4J4RWMdzGAEPX2Kb9eBElfQ
-----END PRIVATE KEY-----
",
};

pub(super) const ED_KEY: OtherKey = OtherKey {
    kid: "ed",
    algorithm: Algorithm::EdDSA,
    jwk: || {
        json!({
            "kty": "OKP", "kid": "ed", "use": "sig", "crv": "Ed25519",
            "x": "QF8lq90shoiNjOIXhcQMdBAq0sT0ovNLgbfev4864Sw",
        })
    },
    private_pem: "-----BEGIN PRIVATE KEY-----
MC4CAQAwBQYDK2VwBCIEIDjNZttWaFhq5wbpYGeQS+QkZdjqhFIrKqWycQmA7Cci
-----END PRIVATE KEY-----
",
};

/// Key generation is slow; every test shares the same two keys.
pub(super) static KEYS: LazyLock<[TestKey; 2]> =
    LazyLock::new(|| [TestKey::generate("current"), TestKey::generate("next")]);

/// A request to the token endpoint: `Authorization` header and form.
pub(super) type TokenRequest = (Option<String>, HashMap<String, String>);

/// A fake provider serving a discovery document, a JWKS and a token
/// endpoint that tests can change, take down and inspect.
#[derive(Clone)]
pub(super) struct Provider {
    pub(super) issuer: String,
    pub(super) keys: Arc<Mutex<Vec<Value>>>,
    pub(super) down: Arc<AtomicBool>,
    pub(super) discovery_requests: Arc<AtomicUsize>,
    /// Status and body the token endpoint answers with.
    pub(super) token_response: Arc<Mutex<(StatusCode, Value)>>,
    pub(super) token_requests: Arc<Mutex<Vec<TokenRequest>>>,
}

impl Provider {
    pub(super) async fn start(keys: Vec<Value>) -> Self {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let provider = Self {
            issuer: format!("http://{}/realms/test", listener.local_addr().unwrap()),
            keys: Arc::new(Mutex::new(keys)),
            down: Arc::new(AtomicBool::new(false)),
            discovery_requests: Arc::new(AtomicUsize::new(0)),
            token_response: Arc::new(Mutex::new((
                StatusCode::BAD_REQUEST,
                json!({ "error": "invalid_grant" }),
            ))),
            token_requests: Arc::default(),
        };
        let app = Router::new()
            .route(
                "/realms/test/.well-known/openid-configuration",
                get(|State(provider): State<Provider>| async move {
                    provider.discovery_requests.fetch_add(1, Ordering::SeqCst);
                    if provider.down.load(Ordering::SeqCst) {
                        return StatusCode::SERVICE_UNAVAILABLE.into_response();
                    }
                    Json(json!({
                        "issuer": provider.issuer,
                        "jwks_uri": format!("{}/certs", provider.issuer),
                        "authorization_endpoint": format!("{}/auth", provider.issuer),
                        "token_endpoint": format!("{}/token", provider.issuer),
                        "end_session_endpoint": format!("{}/logout", provider.issuer),
                        "response_types_supported": ["code"],
                        "subject_types_supported": ["public"],
                        "id_token_signing_alg_values_supported": ["RS256", "HS256"],
                    }))
                    .into_response()
                }),
            )
            .route(
                "/realms/test/token",
                post(
                    |State(provider): State<Provider>,
                     headers: HeaderMap,
                     Form(form): Form<HashMap<String, String>>| async move {
                        let authorization = headers
                            .get(header::AUTHORIZATION)
                            .map(|value| value.to_str().unwrap().to_owned());
                        provider
                            .token_requests
                            .lock()
                            .unwrap()
                            .push((authorization, form));
                        let (status, body) = provider.token_response.lock().unwrap().clone();
                        (status, Json(body)).into_response()
                    },
                ),
            )
            .route(
                "/realms/test/certs",
                get(|State(provider): State<Provider>| async move {
                    let keys = provider.keys.lock().unwrap().clone();
                    Json(json!({ "keys": keys })).into_response()
                }),
            )
            .with_state(provider.clone());
        tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
        provider
    }

    pub(super) fn config(&self) -> OidcConfig {
        OidcConfig {
            issuer: self.issuer.clone(),
            audience: "https://schplitt.example".to_owned(),
            app_client_id: "schplitt-app".to_owned(),
        }
    }

    pub(super) fn verifier(&self) -> JwksTokenVerifier {
        JwksTokenVerifier::new(self.config()).unwrap()
    }

    /// A verifier that treats keys as stale and may refresh at once.
    pub(super) fn eager_verifier(&self) -> JwksTokenVerifier {
        let mut verifier = self.verifier();
        verifier.keys.max_key_age = Duration::ZERO;
        verifier.keys.min_refresh_interval = Duration::ZERO;
        verifier
    }

    pub(super) fn web_config(&self) -> WebClientConfig {
        WebClientConfig {
            issuer: self.issuer.clone(),
            client_id: "schplitt-web".to_owned(),
            client_secret: "s3cret:with/odd chars".to_owned(),
            redirect_uri: "https://schplitt.example/api/v1/auth/callback".to_owned(),
            post_logout_redirect_uri: "https://schplitt.example/".to_owned(),
        }
    }

    pub(super) fn identity_provider(&self) -> OidcIdentityProvider {
        OidcIdentityProvider::new(self.web_config()).unwrap()
    }

    /// Makes the token endpoint answer with this ID token.
    pub(super) fn issue_id_token(&self, id_token: &str) {
        *self.token_response.lock().unwrap() = (
            StatusCode::OK,
            json!({ "access_token": "opaque", "token_type": "Bearer", "id_token": id_token }),
        );
    }

    pub(super) fn requests(&self) -> usize {
        self.discovery_requests.load(Ordering::SeqCst)
    }

    pub(super) fn claims(&self) -> Value {
        json!({
            "iss": self.issuer,
            "sub": "user-123",
            "aud": ["https://schplitt.example", "account"],
            "azp": "schplitt-app",
            "exp": now() + 300,
            "iat": now(),
            "email": "alice@example.com",
            "email_verified": true,
            "name": "Alice Example",
            "preferred_username": "alice@example.com",
            "locale": "de",
        })
    }

    /// Claims of an ID token for the web client's sign-in attempt.
    pub(super) fn id_token_claims(&self, nonce: &str) -> Value {
        json!({
            "iss": self.issuer,
            "sub": "user-123",
            "aud": "schplitt-web",
            "azp": "schplitt-web",
            "nonce": nonce,
            "exp": now() + 300,
            "iat": now(),
            "email": "alice@example.com",
            "email_verified": true,
            "name": "Alice Example",
        })
    }
}

impl Provider {
    /// Claims of a logout token for the web client, as Keycloak sends
    /// them on the back channel.
    pub(super) fn logout_token_claims(&self) -> Value {
        json!({
            "iss": self.issuer,
            "sub": "user-123",
            "aud": "schplitt-web",
            "sid": "provider-session-1",
            "iat": now(),
            "exp": now() + 300,
            "jti": "logout-1",
            "typ": "Logout",
            "events": { "http://schemas.openid.net/event/backchannel-logout": {} },
        })
    }
}

fn now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_secs()
}
