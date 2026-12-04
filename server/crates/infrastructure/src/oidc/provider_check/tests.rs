//! The provider check against the fake provider and hand-written documents.

use serde_json::json;

use super::*;
use crate::oidc::fake_provider::{KEYS, Provider};

fn missing(findings: &[Finding]) -> Vec<&str> {
    findings
        .iter()
        .filter(|finding| finding.verdict == Verdict::Missing)
        .map(|finding| finding.text.as_str())
        .collect()
}

#[tokio::test]
async fn the_fake_provider_has_what_schplitt_needs() {
    let provider = Provider::start(vec![KEYS[0].jwk()]).await;
    let findings = check_provider(&provider.issuer).await.unwrap();
    assert!(missing(&findings).is_empty(), "{findings:#?}");
    // It announces neither PKCE, revocation nor back-channel logout.
    let optional = findings
        .iter()
        .filter(|finding| finding.verdict == Verdict::Optional)
        .count();
    assert_eq!(optional, 3, "{findings:#?}");
}

#[tokio::test]
async fn a_provider_without_usable_keys_does_not_do() {
    let hmac_only = json!({ "kty": "oct", "kid": "h", "k": "c2VjcmV0" });
    let provider = Provider::start(vec![hmac_only]).await;
    let findings = check_provider(&provider.issuer).await.unwrap();
    assert_eq!(missing(&findings).len(), 1, "{findings:#?}");
    assert!(missing(&findings)[0].contains("no signing key"));
}

#[test]
fn reads_what_the_discovery_document_offers() {
    let document = json!({
        "issuer": "https://auth.example/",
        "authorization_endpoint": "https://auth.example/auth",
        "token_endpoint": "https://auth.example/token",
        "response_types_supported": ["code", "id_token"],
        "code_challenge_methods_supported": ["plain", "S256"],
        "id_token_signing_alg_values_supported": ["EdDSA"],
        "end_session_endpoint": "https://auth.example/logout",
        "revocation_endpoint": "https://auth.example/revoke",
        "backchannel_logout_supported": true,
    });
    let findings = discovery_findings("https://auth.example/", &document);
    assert!(
        findings
            .iter()
            .all(|finding| finding.verdict == Verdict::Fine),
        "{findings:#?}"
    );

    let wrong = json!({
        "issuer": "https://auth.example",
        "response_types_supported": ["token"],
        "id_token_signing_alg_values_supported": ["HS256"],
    });
    let findings = discovery_findings("https://auth.example/", &wrong);
    // Issuer, two endpoints, the code flow and the algorithm.
    assert_eq!(missing(&findings).len(), 5, "{findings:#?}");
}
