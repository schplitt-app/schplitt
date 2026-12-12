//! Agent token verification against a fake provider with real RSA keys.

use application::ports::{AgentIdentity, AgentTokenVerifier as _, AuthError};
use serde_json::{Value, json};

use super::{AgentTokenConfig, AgentTokenVerifier};
use crate::oidc::fake_provider::{KEYS, Provider};

const RESOURCE: &str = "https://schplitt.example/mcp";

fn verifier(provider: &Provider) -> AgentTokenVerifier {
    AgentTokenVerifier::new(AgentTokenConfig {
        issuer: provider.issuer.clone(),
        resource: RESOURCE.to_owned(),
    })
    .unwrap()
}

/// What Keycloak issues to an AI app registered on the fly.
fn agent_claims(provider: &Provider) -> Value {
    let mut claims = provider.claims();
    claims["aud"] = json!(RESOURCE);
    claims["azp"] = json!("https://claude.ai/oauth/mcp-oauth-client-metadata");
    claims["scope"] = json!("openid schplitt:agent profile");
    claims
}

fn invalid(result: Result<AgentIdentity, AuthError>) -> String {
    match result {
        Err(AuthError::InvalidToken(reason)) => reason,
        other => panic!("expected an invalid token, got {other:?}"),
    }
}

#[tokio::test]
async fn accepts_an_agent_token_from_any_client() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let identity = verifier(&provider)
        .verify(&KEYS[0].sign(&agent_claims(&provider)))
        .await
        .unwrap();
    assert_eq!(identity.user.subject, "user-123");
    assert_eq!(identity.user.email.as_deref(), Some("alice@example.com"));
    assert_eq!(
        identity.client_id,
        "https://claude.ai/oauth/mcp-oauth-client-metadata"
    );
}

#[tokio::test]
async fn refuses_the_apps_tokens() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let reason = invalid(
        verifier(&provider)
            .verify(&KEYS[0].sign(&provider.claims()))
            .await,
    );
    assert!(
        reason.contains("Audience") || reason.contains("audience"),
        "{reason}"
    );
}

#[tokio::test]
async fn refuses_tokens_without_the_agent_scope() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    for scope in [
        json!(null),
        json!("openid profile"),
        json!("schplitt:agents"),
    ] {
        let mut claims = agent_claims(&provider);
        claims["scope"] = scope;
        let reason = invalid(verifier(&provider).verify(&KEYS[0].sign(&claims)).await);
        assert_eq!(reason, "no schplitt:agent scope");
    }
}
