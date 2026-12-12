//! `schplitt check-idp`: what an identity provider offers that Schplitt
//! needs (ADR 0002), read from its discovery document and signing keys.
//! What only the provider's settings show (clients, redirect URIs, the
//! audience) cannot be checked from outside and is left to the operator.

use jsonwebtoken::jwk::Jwk;
use serde_json::Value;

use super::AGENT_SCOPE;
use super::discovery::{get_json, http_client};
use super::signing_key_cache::signing_key;

/// How a finding counts.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Verdict {
    /// What Schplitt needs is there.
    Fine,
    /// Something optional is missing; Schplitt works with less.
    Optional,
    /// Schplitt cannot work with the provider like this.
    Missing,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Finding {
    pub verdict: Verdict,
    pub text: String,
}

fn finding(verdict: Verdict, text: impl Into<String>) -> Finding {
    Finding {
        verdict,
        text: text.into(),
    }
}

/// The signing algorithms Schplitt accepts (ADR 0002).
const ACCEPTED_ALGORITHMS: [&str; 6] = ["RS256", "RS384", "RS512", "ES256", "ES384", "EdDSA"];

/// Checks the provider at `issuer`.
///
/// # Errors
///
/// The reason if its discovery document cannot be read at all.
pub async fn check_provider(issuer: &str) -> Result<Vec<Finding>, String> {
    let http = http_client().map_err(|error| error.to_string())?;
    let url = format!(
        "{}/.well-known/openid-configuration",
        issuer.trim_end_matches('/')
    );
    let document: Value = get_json(&http, &url)
        .await
        .map_err(|error| format!("cannot read {url}: {error}"))?;
    let mut findings = discovery_findings(issuer, &document);
    findings.extend(agent_findings(&document));
    findings.push(match document["jwks_uri"].as_str() {
        Some(jwks_uri) => match get_json::<Value>(&http, jwks_uri).await {
            Ok(key_set) => key_finding(&key_set),
            Err(error) => finding(
                Verdict::Missing,
                format!("signing keys cannot be read: {error}"),
            ),
        },
        None => finding(Verdict::Missing, "the discovery document names no jwks_uri"),
    });
    Ok(findings)
}

/// What the discovery document says.
fn discovery_findings(issuer: &str, document: &Value) -> Vec<Finding> {
    let mut findings = Vec::new();
    let strings = |name: &str| -> Vec<String> {
        document[name].as_array().map_or_default(|values| {
            values
                .iter()
                .filter_map(|value| value.as_str().map(str::to_owned))
                .collect()
        })
    };
    let has = |name: &str| {
        document[name]
            .as_str()
            .is_some_and(|value| !value.is_empty())
    };

    findings.push(match document["issuer"].as_str() {
        Some(named) if named == issuer => finding(Verdict::Fine, format!("issuer {named}")),
        Some(named) => finding(
            Verdict::Missing,
            format!("the provider calls itself {named}; set OIDC_ISSUER to exactly that"),
        ),
        None => finding(Verdict::Missing, "the discovery document names no issuer"),
    });
    for endpoint in ["authorization_endpoint", "token_endpoint"] {
        if !has(endpoint) {
            findings.push(finding(Verdict::Missing, format!("no {endpoint}")));
        }
    }
    let response_types = strings("response_types_supported");
    findings.push(if response_types.iter().any(|kind| kind == "code") {
        finding(Verdict::Fine, "authorization code flow")
    } else {
        finding(
            Verdict::Missing,
            "no authorization code flow (response type code)",
        )
    });
    let challenges = strings("code_challenge_methods_supported");
    findings.push(if challenges.iter().any(|method| method == "S256") {
        finding(Verdict::Fine, "PKCE with S256")
    } else {
        finding(
            Verdict::Optional,
            "PKCE with S256 is not announced; the app and the web sign-in use it, check that the provider takes it",
        )
    });
    let id_algorithms = strings("id_token_signing_alg_values_supported");
    findings.push(
        if id_algorithms
            .iter()
            .any(|algorithm| ACCEPTED_ALGORITHMS.contains(&algorithm.as_str()))
        {
            finding(Verdict::Fine, "ID tokens with an accepted signature")
        } else {
            finding(
                Verdict::Missing,
                format!(
                    "ID tokens are signed with {}; Schplitt takes {}",
                    id_algorithms.join(", "),
                    ACCEPTED_ALGORITHMS.join(", ")
                ),
            )
        },
    );
    findings.push(if has("end_session_endpoint") {
        finding(
            Verdict::Fine,
            "signing out at the provider (end_session_endpoint)",
        )
    } else {
        finding(
            Verdict::Optional,
            "no end_session_endpoint: signing out of Schplitt leaves the provider's session",
        )
    });
    findings.push(if has("revocation_endpoint") {
        finding(Verdict::Fine, "token revocation")
    } else {
        finding(
            Verdict::Optional,
            "no revocation_endpoint: the app cannot end its refresh token when signing out",
        )
    });
    findings.push(
        if document["backchannel_logout_supported"] == Value::Bool(true) {
            finding(Verdict::Fine, "back-channel logout")
        } else {
            finding(
                Verdict::Optional,
                "no back-channel logout: signing out at the provider leaves web sessions until they expire",
            )
        },
    );
    findings
}

/// What AI apps need to sign in for the MCP endpoint (ADR 0012). It is
/// optional, so nothing here fails the check.
fn agent_findings(document: &Value) -> Vec<Finding> {
    let scopes = document["scopes_supported"]
        .as_array()
        .map_or_default(|scopes| scopes.iter().filter_map(Value::as_str).collect::<Vec<_>>());
    let metadata_documents = document["client_id_metadata_document_supported"] == Value::Bool(true);
    let registration = document["registration_endpoint"]
        .as_str()
        .is_some_and(|value| !value.is_empty());
    vec![
        if scopes.contains(&AGENT_SCOPE) {
            finding(Verdict::Fine, format!("AI apps: scope {AGENT_SCOPE}"))
        } else {
            finding(
                Verdict::Optional,
                format!(
                    "AI apps: the scope {AGENT_SCOPE} is not announced; with MCP on, AI apps cannot ask for it"
                ),
            )
        },
        if metadata_documents {
            finding(
                Verdict::Fine,
                "AI apps: client ID metadata documents (such as Claude's)",
            )
        } else {
            finding(
                Verdict::Optional,
                "AI apps: no client ID metadata documents; apps that sign in with one, such as Claude, cannot",
            )
        },
        if registration {
            finding(Verdict::Fine, "AI apps: dynamic client registration")
        } else {
            finding(
                Verdict::Optional,
                "AI apps: no dynamic client registration; apps without a metadata document cannot sign in",
            )
        },
    ]
}

/// Whether the key set has a key Schplitt can verify tokens with.
fn key_finding(key_set: &Value) -> Finding {
    let usable = key_set["keys"].as_array().map_or_default(|keys| {
        keys.iter()
            .filter_map(|key| serde_json::from_value::<Jwk>(key.clone()).ok())
            .filter(|jwk| signing_key(jwk).is_some())
            .count()
    });
    if usable == 0 {
        finding(
            Verdict::Missing,
            format!(
                "no signing key Schplitt can use; it takes {}",
                ACCEPTED_ALGORITHMS.join(", ")
            ),
        )
    } else {
        finding(Verdict::Fine, format!("{usable} usable signing key(s)"))
    }
}

#[cfg(test)]
mod tests;
