//! Verifying the apps' access tokens, and the claims Schplitt reads from
//! access and ID tokens.

use std::time::{Duration, UNIX_EPOCH};

use application::ports::{AuthError, VerifiedIdentity};
use jsonwebtoken::{Algorithm, Validation, decode, decode_header};
use serde::de::DeserializeOwned;
use serde::{Deserialize, Deserializer};

use super::signing_key_cache::SigningKeyCache;

/// Tolerated clock difference between provider and server.
pub(super) const LEEWAY_SECONDS: u64 = 30;
/// OIDC Core limits `sub` to 255 ASCII characters; so does the database.
const MAX_SUBJECT_CHARS: usize = 255;

/// `iss`, `aud`, `exp` and `nbf` are checked by `jsonwebtoken` before this
/// is used.
#[derive(Deserialize)]
pub(super) struct TokenClaims {
    pub(super) azp: Option<String>,
    /// RFC 9068 access tokens name the client here instead of `azp`.
    pub(super) client_id: Option<String>,
    #[serde(flatten)]
    identity: IdentityClaims,
}

/// The claims of a verified access or ID token that make up the caller's
/// identity.
#[derive(Deserialize)]
pub(super) struct IdentityClaims {
    #[serde(rename = "iss")]
    pub(super) issuer: String,
    #[serde(rename = "sub")]
    pub(super) subject: String,
    pub(super) email: Option<String>,
    #[serde(default, deserialize_with = "flag")]
    pub(super) email_verified: bool,
    pub(super) name: Option<String>,
    pub(super) preferred_username: Option<String>,
    pub(super) locale: Option<String>,
    /// Seconds since 1970 (OIDC Core 2).
    #[serde(default, deserialize_with = "seconds")]
    pub(super) auth_time: Option<u64>,
}

/// A whole number, else nothing: a claim only some features need must not
/// keep anyone from signing in.
fn seconds<'de, D: Deserializer<'de>>(deserializer: D) -> Result<Option<u64>, D::Error> {
    Ok(serde_json::Value::deserialize(deserializer)?.as_u64())
}

/// `true`, or the string `"true"` that some providers send instead.
fn flag<'de, D: Deserializer<'de>>(deserializer: D) -> Result<bool, D::Error> {
    #[derive(Deserialize)]
    #[serde(untagged)]
    enum Flag {
        Bool(bool),
        Text(String),
    }
    Ok(match Option::<Flag>::deserialize(deserializer)? {
        Some(Flag::Bool(value)) => value,
        Some(Flag::Text(text)) => text.eq_ignore_ascii_case("true"),
        None => false,
    })
}

/// Checks for tokens from `issuer` meant for `audience`. An audience that
/// is a URL, such as the default `PUBLIC_URL` (ADR 0002), matches with or
/// without a trailing slash: the provider writes it as configured.
pub(super) fn validation(issuer: &str, audience: &str) -> Validation {
    // The algorithm is set per token from its key (`decode_verified`).
    let mut validation = Validation::new(Algorithm::RS256);
    validation.set_issuer(&[issuer]);
    let bare = audience.trim_end_matches('/');
    validation.set_audience(&[bare.to_owned(), format!("{bare}/")]);
    validation.set_required_spec_claims(&["exp", "iss", "aud", "sub"]);
    validation.validate_nbf = true;
    validation.leeway = LEEWAY_SECONDS;
    validation
}

/// Checks signature, algorithm and the claims in `validation`.
pub(super) async fn decode_verified<T: DeserializeOwned>(
    token: &str,
    keys: &SigningKeyCache,
    validation: &Validation,
) -> Result<T, AuthError> {
    let invalid = |error: jsonwebtoken::errors::Error| AuthError::InvalidToken(error.to_string());
    let header = decode_header(token).map_err(invalid)?;
    let kid = header
        .kid
        .ok_or_else(|| AuthError::InvalidToken("no key ID in header".to_owned()))?;
    let key = keys.key(&kid).await?;
    // Only asymmetric algorithms of the key's own type count (ADR 0002):
    // this rules out `none` and HMAC with a public key.
    if !key.algorithms.contains(&header.alg) {
        return Err(AuthError::InvalidToken(format!(
            "algorithm {:?} does not fit the key",
            header.alg
        )));
    }
    let mut validation = validation.clone();
    validation.algorithms = vec![header.alg];
    Ok(decode::<T>(token, &key.key, &validation)
        .map_err(invalid)?
        .claims)
}

impl TokenClaims {
    pub(super) fn into_identity(self) -> Result<VerifiedIdentity, AuthError> {
        self.identity.into_identity()
    }
}

impl IdentityClaims {
    /// The caller's identity; only a verified e-mail address is kept, and
    /// subjects the database cannot hold are rejected.
    pub(super) fn into_identity(self) -> Result<VerifiedIdentity, AuthError> {
        if self.subject.is_empty() || self.subject.chars().count() > MAX_SUBJECT_CHARS {
            return Err(AuthError::InvalidToken(
                "subject is empty or too long".to_owned(),
            ));
        }
        Ok(VerifiedIdentity {
            issuer: self.issuer,
            subject: self.subject,
            email: self.email.filter(|_| self.email_verified),
            name: self.name,
            preferred_username: self.preferred_username,
            locale: self.locale,
            authenticated_at: self
                .auth_time
                .and_then(|seconds| UNIX_EPOCH.checked_add(Duration::from_secs(seconds))),
        })
    }
}
