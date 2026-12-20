//! Token verification against a fake provider with real RSA keys.

use std::sync::atomic::Ordering;
use std::time::{Duration, UNIX_EPOCH};

use application::ports::{AuthError, TokenVerifier, VerifiedIdentity};
use jsonwebtoken::{Algorithm, EncodingKey, Header, encode};
use serde_json::{Value, json};

use super::{JwksTokenVerifier, OidcConfig};
use crate::oidc::OidcSetupError;
use crate::oidc::fake_provider::{EC_KEY, ED_KEY, KEYS, Provider};

fn with(mut claims: Value, key: &str, value: Value) -> Value {
    claims[key] = value;
    claims
}

fn without(mut claims: Value, key: &str) -> Value {
    claims.as_object_mut().unwrap().remove(key);
    claims
}

/// Keycloak also publishes an encryption key; it must be ignored.
fn encryption_key() -> Value {
    with(
        with(KEYS[1].jwk(), "use", json!("enc")),
        "alg",
        json!("RSA-OAEP"),
    )
}

fn invalid(result: Result<VerifiedIdentity, AuthError>) -> String {
    match result {
        Err(AuthError::InvalidToken(reason)) => reason,
        other => panic!("expected an invalid token, got {other:?}"),
    }
}

fn unavailable(result: &Result<VerifiedIdentity, AuthError>) {
    assert!(
        matches!(result, Err(AuthError::ProviderUnavailable(_))),
        "expected provider unavailable, got {result:?}"
    );
}

#[tokio::test]
async fn accepts_a_valid_token_and_maps_the_claims() {
    let provider = Provider::start(vec![KEYS[0].jwk(), encryption_key()]).await;
    let identity = provider
        .verifier()
        .verify(&KEYS[0].sign(&provider.claims()))
        .await
        .unwrap();
    assert_eq!(
        identity,
        VerifiedIdentity {
            issuer: provider.issuer.clone(),
            subject: "user-123".to_owned(),
            email: Some("alice@example.com".to_owned()),
            name: Some("Alice Example".to_owned()),
            preferred_username: Some("alice@example.com".to_owned()),
            locale: Some("de".to_owned()),
            authenticated_at: None,
        }
    );
}

#[tokio::test]
async fn keeps_only_verified_emails_and_reads_text_flags() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.verifier();
    for (flag, kept) in [
        (json!(false), false),
        (json!("true"), true),
        (json!("false"), false),
        (json!(null), false),
    ] {
        let token = KEYS[0].sign(&with(provider.claims(), "email_verified", flag));
        assert_eq!(verifier.verify(&token).await.unwrap().email.is_some(), kept);
    }
    let token = KEYS[0].sign(&without(provider.claims(), "email_verified"));
    assert_eq!(verifier.verify(&token).await.unwrap().email, None);
}

#[tokio::test]
async fn rejects_tokens_meant_for_someone_else() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.verifier();
    let claims = provider.claims();
    for (field, value) in [
        ("iss", json!("https://evil.example/realms/test")),
        ("aud", json!(["account"])),
        // Another deployment's tokens (ADR 0002).
        ("aud", json!(["https://other.example"])),
        ("aud", json!(["https://schplitt.example.evil"])),
        ("azp", json!("schplitt-web")),
        ("exp", json!(1_000_000_000)),
        ("nbf", json!(4_000_000_000_u64)),
        ("sub", json!("")),
        ("sub", json!("x".repeat(256))),
    ] {
        let token = KEYS[0].sign(&with(claims.clone(), field, value));
        invalid(verifier.verify(&token).await);
    }
    invalid(
        verifier
            .verify(&KEYS[0].sign(&without(claims.clone(), "sub")))
            .await,
    );
}

#[tokio::test]
async fn accepts_the_audience_url_with_or_without_a_trailing_slash() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let token = KEYS[0].sign(&with(
        provider.claims(),
        "aud",
        json!("https://schplitt.example/"),
    ));
    provider.verifier().verify(&token).await.unwrap();
    let mut config = provider.config();
    config.audience = "https://schplitt.example/".to_owned();
    let token = KEYS[0].sign(&provider.claims());
    JwksTokenVerifier::new(config)
        .unwrap()
        .verify(&token)
        .await
        .unwrap();
}

#[tokio::test]
async fn requires_the_app_client_in_azp_or_client_id() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.verifier();
    let no_client = without(provider.claims(), "azp");
    assert!(invalid(verifier.verify(&KEYS[0].sign(&no_client)).await).contains("(none)"));
    let rfc_9068 = with(no_client, "client_id", json!("schplitt-app"));
    verifier.verify(&KEYS[0].sign(&rfc_9068)).await.unwrap();
}

#[tokio::test]
async fn rejects_other_algorithms_and_garbage() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.verifier();
    let mut header = Header::new(Algorithm::HS256);
    header.kid = Some("current".to_owned());
    let hmac = encode(
        &header,
        &provider.claims(),
        &EncodingKey::from_secret(b"guess").unwrap(),
    )
    .unwrap();
    assert!(invalid(verifier.verify(&hmac).await).contains("HS256"));
    invalid(verifier.verify("not.a.token").await);
}

#[tokio::test]
async fn rejects_unknown_keys_and_asks_to_retry_while_throttled() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.verifier();
    let foreign = KEYS[1].sign(&provider.claims());
    assert!(invalid(verifier.verify(&foreign).await).contains("unknown key"));
    // Within the refresh interval the key might have been rotated in
    // moments ago, so the caller is told to retry, not to sign in again.
    unavailable(&verifier.verify(&foreign).await);
    assert_eq!(provider.requests(), 1);
}

#[tokio::test]
async fn picks_up_a_rotated_key() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.eager_verifier();
    verifier
        .verify(&KEYS[0].sign(&provider.claims()))
        .await
        .unwrap();
    provider.keys.lock().unwrap().push(KEYS[1].jwk());
    verifier
        .verify(&KEYS[1].sign(&provider.claims()))
        .await
        .unwrap();
}

#[tokio::test]
async fn stops_accepting_a_removed_key_once_the_keys_are_stale() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.eager_verifier();
    let token = KEYS[0].sign(&provider.claims());
    verifier.verify(&token).await.unwrap();
    *provider.keys.lock().unwrap() = vec![KEYS[1].jwk()];
    assert!(invalid(verifier.verify(&token).await).contains("unknown key"));
}

#[tokio::test]
async fn keeps_stale_keys_while_the_provider_is_down() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.eager_verifier();
    let token = KEYS[0].sign(&provider.claims());
    verifier.verify(&token).await.unwrap();
    provider.down.store(true, Ordering::SeqCst);
    verifier.verify(&token).await.unwrap();
    assert_eq!(provider.requests(), 2);
}

#[tokio::test]
async fn throttles_failed_fetches() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    provider.down.store(true, Ordering::SeqCst);
    let verifier = provider.verifier();
    let token = KEYS[0].sign(&provider.claims());
    unavailable(&verifier.verify(&token).await);
    unavailable(&verifier.verify(&token).await);
    assert_eq!(provider.requests(), 1);
}

#[test]
fn checks_the_issuer_url_up_front() {
    let config = |issuer: &str| OidcConfig {
        issuer: issuer.to_owned(),
        audience: "schplitt-api".to_owned(),
        app_client_id: "schplitt-app".to_owned(),
    };
    for issuer in [
        "",
        "localhost:8180/realms/schplitt",
        "ftp://auth.example",
        "https://",
    ] {
        assert!(
            matches!(
                JwksTokenVerifier::new(config(issuer)),
                Err(OidcSetupError::InvalidIssuer(_))
            ),
            "accepted {issuer:?}"
        );
    }
    // Some providers (Auth0, for one) end their issuer with a slash.
    assert!(JwksTokenVerifier::new(config("https://tenant.auth0.example/")).is_ok());
}

#[tokio::test]
async fn accepts_ec_and_ed25519_keys() {
    let provider = Provider::start(vec![(EC_KEY.jwk)(), (ED_KEY.jwk)()]).await;
    let verifier = provider.verifier();
    for key in [EC_KEY, ED_KEY] {
        verifier
            .verify(&key.sign(&provider.claims()))
            .await
            .unwrap_or_else(|error| panic!("{:?}: {error:?}", key.algorithm));
    }
}

#[tokio::test]
async fn refuses_an_algorithm_that_does_not_fit_the_key() {
    // The RSA key named "current", a token that says ES256.
    let provider = Provider::start(vec![KEYS[0].jwk(), (EC_KEY.jwk)()]).await;
    let mut mismatched = EC_KEY;
    mismatched.kid = "current";
    let reason = invalid(
        provider
            .verifier()
            .verify(&mismatched.sign(&provider.claims()))
            .await,
    );
    assert!(reason.contains("does not fit"), "{reason}");
    // A key that names its algorithm is used only with it.
    let rs384_only = with(KEYS[0].jwk(), "alg", json!("RS384"));
    let provider = Provider::start(vec![rs384_only]).await;
    let reason = invalid(
        provider
            .verifier()
            .verify(&KEYS[0].sign(&provider.claims()))
            .await,
    );
    assert!(reason.contains("does not fit"), "{reason}");
}

#[tokio::test]
async fn reads_when_the_user_signed_in_but_never_fails_over_it() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let verifier = provider.verifier();
    let at = UNIX_EPOCH + Duration::from_secs(1_797_777_554);
    for (value, expected) in [
        (json!(1_797_777_554_u64), Some(at)),
        (json!("1797777554"), None),
        (json!(-1), None),
        (json!(null), None),
    ] {
        let token = KEYS[0].sign(&with(provider.claims(), "auth_time", value));
        let identity = verifier.verify(&token).await.unwrap();
        assert_eq!(identity.authenticated_at, expected);
    }
}
