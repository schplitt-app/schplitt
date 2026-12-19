//! The web sign-in against a fake provider with real RSA keys.

use std::collections::HashMap;
use std::sync::atomic::Ordering;
use std::time::Duration;

use application::ports::{
    AuthorizationParameters, IdentityProvider, LoginError, PendingLogin, ProviderLogout,
};
use axum::http::StatusCode;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use jsonwebtoken::{Algorithm, EncodingKey, Header, encode};
use openidconnect::{PkceCodeChallenge, PkceCodeVerifier};
use serde_json::json;
use url::Url;

use crate::oidc::fake_provider::{KEYS, Provider};

fn query(url: &str) -> HashMap<String, String> {
    Url::parse(url)
        .unwrap()
        .query_pairs()
        .into_owned()
        .collect()
}

fn pending() -> PendingLogin {
    PendingLogin {
        state: "state-1".to_owned(),
        nonce: "nonce-1".to_owned(),
        code_verifier: "verifier-1".to_owned(),
    }
}

fn rejected<T: std::fmt::Debug>(result: Result<T, LoginError>) -> String {
    match result {
        Err(LoginError::Rejected(reason)) => reason,
        other => panic!("expected a rejection, got {other:?}"),
    }
}

#[tokio::test]
async fn sends_the_browser_to_the_provider_with_pkce() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let request = client.authorization_request(None).await.unwrap();

    assert!(
        request
            .url
            .starts_with(&format!("{}/auth?", provider.issuer))
    );
    let params = query(&request.url);
    assert_eq!(params["response_type"], "code");
    assert_eq!(params["client_id"], "schplitt-web");
    assert_eq!(
        params["redirect_uri"],
        "https://schplitt.example/api/v1/auth/callback"
    );
    assert_eq!(params["scope"], "openid profile email");
    assert_eq!(params["state"], request.pending.state);
    assert_eq!(params["nonce"], request.pending.nonce);
    assert_eq!(params["code_challenge_method"], "S256");
    let verifier = PkceCodeVerifier::new(request.pending.code_verifier.clone());
    assert_eq!(
        &params["code_challenge"],
        PkceCodeChallenge::from_code_verifier_sha256(&verifier).as_str()
    );
    assert!(!params.contains_key("code_verifier"));

    let next = client.authorization_request(None).await.unwrap();
    assert_ne!(next.pending.state, request.pending.state);
    assert_ne!(next.pending.nonce, request.pending.nonce);
    assert_ne!(next.pending.code_verifier, request.pending.code_verifier);
}

#[tokio::test]
async fn adds_the_provider_parameters_it_is_given() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let extra = AuthorizationParameters::parse("kc_action=webauthn-register-passwordless").unwrap();

    let request = client.authorization_request(Some(&extra)).await.unwrap();

    let params = query(&request.url);
    assert_eq!(params["kc_action"], "webauthn-register-passwordless");
    assert_eq!(params["state"], request.pending.state);
    assert_eq!(params["scope"], "openid profile email");
}

#[tokio::test]
async fn redeems_the_code_and_verifies_the_id_token() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let id_token = KEYS[0].sign(&provider.id_token_claims("nonce-1"));
    provider.issue_id_token(&id_token);

    let login = provider
        .identity_provider()
        .redeem("code-1", &pending())
        .await
        .unwrap();
    assert_eq!(login.id_token, id_token);
    assert_eq!(login.identity.subject, "user-123");
    assert_eq!(login.identity.issuer, provider.issuer);
    assert_eq!(login.identity.email.as_deref(), Some("alice@example.com"));

    let requests = provider.token_requests.lock().unwrap();
    let (authorization, form) = &requests[0];
    let credentials = STANDARD.encode("schplitt-web:s3cret%3Awith%2Fodd+chars");
    assert_eq!(
        authorization.as_deref(),
        Some(format!("Basic {credentials}").as_str())
    );
    assert_eq!(form["grant_type"], "authorization_code");
    assert_eq!(form["code"], "code-1");
    assert_eq!(form["code_verifier"], "verifier-1");
    assert_eq!(
        form["redirect_uri"],
        "https://schplitt.example/api/v1/auth/callback"
    );
}

#[tokio::test]
async fn rejects_id_tokens_of_other_attempts_and_clients() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let claims = provider.id_token_claims("nonce-1");
    let with = |key: &str, value| {
        let mut claims = claims.clone();
        claims[key] = value;
        KEYS[0].sign(&claims)
    };

    for (token, reason) in [
        (with("nonce", json!("nonce-2")), "Invalid nonce"),
        (with("nonce", json!(null)), "Invalid nonce"),
        (with("aud", json!("schplitt-app")), "Invalid audiences"),
        (with("azp", json!("schplitt-app")), "another client"),
        (with("iss", json!("https://evil.example")), "Invalid issuer"),
        (with("exp", json!(1)), "Expired"),
    ] {
        provider.issue_id_token(&token);
        let reason_given = rejected(client.redeem("code-1", &pending()).await);
        assert!(reason_given.contains(reason), "{reason_given}");
    }
}

#[tokio::test]
async fn reports_refused_codes_and_outages_apart() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();

    let reason = rejected(client.redeem("used-up", &pending()).await);
    assert!(reason.contains("invalid_grant"), "{reason}");

    *provider.token_response.lock().unwrap() = (StatusCode::SERVICE_UNAVAILABLE, json!({}));
    assert!(matches!(
        client.redeem("code-1", &pending()).await,
        Err(LoginError::ProviderUnavailable(_))
    ));
}

#[tokio::test]
async fn retries_discovery_after_an_outage() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    provider.down.store(true, Ordering::SeqCst);
    match client.authorization_request(None).await {
        Err(LoginError::ProviderUnavailable(reason)) => assert!(reason.contains("503"), "{reason}"),
        other => panic!("expected an outage, got {other:?}"),
    }
    provider.down.store(false, Ordering::SeqCst);
    assert!(client.authorization_request(None).await.is_ok());
}

#[tokio::test]
async fn keeps_old_endpoints_while_rediscovery_fails() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let mut client = provider.identity_provider();
    client.authorization_request(None).await.unwrap();
    client.discovery_max_age = Duration::ZERO;
    provider.down.store(true, Ordering::SeqCst);
    let before = provider.requests();
    assert!(client.authorization_request(None).await.is_ok());
    assert_eq!(provider.requests(), before + 1, "no rediscovery was tried");
}

#[tokio::test]
async fn accepts_further_audiences_only_with_our_azp() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let mut claims = provider.id_token_claims("nonce-1");
    claims["aud"] = json!(["schplitt-web", "project-7"]);
    provider.issue_id_token(&KEYS[0].sign(&claims));
    assert!(client.redeem("code-1", &pending()).await.is_ok());

    claims.as_object_mut().unwrap().remove("azp");
    provider.issue_id_token(&KEYS[0].sign(&claims));
    let reason = rejected(client.redeem("code-1", &pending()).await);
    assert!(reason.contains("another client"), "{reason}");
}

#[tokio::test]
async fn tolerates_a_clock_running_slightly_ahead() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let mut claims = provider.id_token_claims("nonce-1");
    let now = claims["iat"].as_u64().unwrap();
    claims["exp"] = json!(now - 10);
    provider.issue_id_token(&KEYS[0].sign(&claims));
    assert!(
        provider
            .identity_provider()
            .redeem("code-1", &pending())
            .await
            .is_ok()
    );
}

#[tokio::test]
async fn reports_an_outage_while_fetching_rotated_keys() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    client.authorization_request(None).await.unwrap();
    provider.issue_id_token(&KEYS[1].sign(&provider.id_token_claims("nonce-1")));
    provider.down.store(true, Ordering::SeqCst);
    assert!(matches!(
        client.redeem("code-1", &pending()).await,
        Err(LoginError::ProviderUnavailable(_))
    ));
}

#[tokio::test]
async fn accepts_keys_the_provider_rotated_in() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    client.authorization_request(None).await.unwrap();
    *provider.keys.lock().unwrap() = vec![KEYS[1].jwk()];
    provider.issue_id_token(&KEYS[1].sign(&provider.id_token_claims("nonce-1")));

    let before = provider.requests();
    assert!(client.redeem("code-1", &pending()).await.is_ok());
    assert_eq!(
        provider.requests(),
        before + 1,
        "keys were not fetched again"
    );
}

#[tokio::test]
async fn rejects_unknown_keys_and_other_algorithms() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let claims = provider.id_token_claims("nonce-1");

    // The fake provider advertises HS256, signed with the client secret;
    // ADR 0002 allows RS256 only.
    let secret = EncodingKey::from_secret(provider.web_config().client_secret.as_bytes()).unwrap();
    let hs256 = encode(&Header::new(Algorithm::HS256), &claims, &secret).unwrap();
    for token in [KEYS[1].sign(&claims), hs256] {
        provider.issue_id_token(&token);
        let reason = rejected(client.redeem("code-1", &pending()).await);
        assert!(reason.contains("signature"), "{reason}");
    }
}

#[tokio::test]
async fn signs_out_at_the_provider_with_the_id_token_as_hint() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let id_token = KEYS[0].sign(&provider.id_token_claims("nonce-1"));
    let url = provider
        .identity_provider()
        .logout_url(&id_token)
        .await
        .unwrap()
        .unwrap();
    assert!(url.starts_with(&format!("{}/logout?", provider.issuer)));
    let params = query(&url);
    assert_eq!(params["id_token_hint"], id_token);
    assert_eq!(params["client_id"], "schplitt-web");
    assert_eq!(
        params["post_logout_redirect_uri"],
        "https://schplitt.example/"
    );
}

fn with(mut claims: serde_json::Value, key: &str, value: serde_json::Value) -> serde_json::Value {
    claims[key] = value;
    claims
}

fn without(mut claims: serde_json::Value, key: &str) -> serde_json::Value {
    claims.as_object_mut().unwrap().remove(key);
    claims
}

#[tokio::test]
async fn accepts_a_logout_token_from_the_back_channel() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let claims = provider.logout_token_claims();

    let logout = client
        .verify_logout_token(&KEYS[0].sign(&claims))
        .await
        .unwrap();
    assert_eq!(
        logout,
        ProviderLogout {
            issuer: provider.issuer.clone(),
            subject: Some("user-123".to_owned()),
            session_id: Some("provider-session-1".to_owned()),
        }
    );
    // Without sid and exp, which the specification does not require.
    let bare = without(without(claims, "sid"), "exp");
    let logout = client
        .verify_logout_token(&KEYS[0].sign(&bare))
        .await
        .unwrap();
    assert_eq!(logout.session_id, None);
    // Only the session, as Rauthy sends it.
    let logout = client
        .verify_logout_token(&KEYS[0].sign(&without(provider.logout_token_claims(), "sub")))
        .await
        .unwrap();
    assert_eq!(logout.subject, None);
    assert_eq!(logout.session_id.as_deref(), Some("provider-session-1"));
}

#[tokio::test]
async fn rejects_logout_tokens_that_are_not_for_us_or_not_logouts() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let client = provider.identity_provider();
    let claims = provider.logout_token_claims();
    for (case, token) in [
        (
            "other issuer",
            with(claims.clone(), "iss", json!("https://evil.example")),
        ),
        (
            "other client",
            with(claims.clone(), "aud", json!("schplitt-app")),
        ),
        ("expired", with(claims.clone(), "exp", json!(1_000_000_000))),
        ("no iat", without(claims.clone(), "iat")),
        ("no event", without(claims.clone(), "events")),
        (
            "other event",
            with(
                claims.clone(),
                "events",
                json!({ "https://example/other": {} }),
            ),
        ),
        ("ID token", with(claims.clone(), "nonce", json!("nonce-1"))),
        (
            "neither user nor session",
            without(without(claims.clone(), "sub"), "sid"),
        ),
    ] {
        let result = client.verify_logout_token(&KEYS[0].sign(&token)).await;
        assert!(
            matches!(result, Err(LoginError::Rejected(_))),
            "{case}: {result:?}"
        );
    }
    // Signed with a key the provider does not publish: just after fetching
    // the keys, the cache asks to try again later, as for access tokens.
    let result = client.verify_logout_token(&KEYS[1].sign(&claims)).await;
    assert!(
        matches!(result, Err(LoginError::ProviderUnavailable(_))),
        "{result:?}"
    );
    rejected(client.verify_logout_token("garbage").await);
}
