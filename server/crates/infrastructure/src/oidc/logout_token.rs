//! Logout tokens from the provider's back channel (OIDC Back-Channel
//! Logout 1.0, section 2.6), checked after their signature.

use std::collections::HashMap;

use application::ports::ProviderLogout;
use jsonwebtoken::Validation;
use serde::Deserialize;
use serde_json::Value;

use super::token_claims::{LEEWAY_SECONDS, validation};

/// The event that makes a JWT a logout token.
const BACKCHANNEL_LOGOUT_EVENT: &str = "http://schemas.openid.net/event/backchannel-logout";

/// Logout tokens from `issuer` for the web client `client_id`. `iat` is
/// required by the claims below; `exp` is checked when present, as the
/// specification only recommends it.
pub(super) fn logout_validation(issuer: &str, client_id: &str) -> Validation {
    let mut validation = validation(issuer, client_id);
    validation.set_required_spec_claims(&["iss", "aud"]);
    validation.leeway = LEEWAY_SECONDS;
    validation
}

/// `iss` and `aud` are checked by `jsonwebtoken` before this is used.
#[derive(Deserialize)]
pub(super) struct LogoutClaims {
    #[serde(rename = "iss")]
    issuer: String,
    #[serde(rename = "sub")]
    subject: Option<String>,
    sid: Option<String>,
    #[allow(dead_code)] // Required to be present; its value does not matter.
    iat: u64,
    #[serde(default)]
    events: HashMap<String, Value>,
    nonce: Option<Value>,
}

impl LogoutClaims {
    /// The logout the token announces; it names the user (`sub`), the
    /// provider's session (`sid`) or both.
    pub(super) fn into_logout(self) -> Result<ProviderLogout, String> {
        if !self
            .events
            .get(BACKCHANNEL_LOGOUT_EVENT)
            .is_some_and(Value::is_object)
        {
            return Err("no back-channel logout event".to_owned());
        }
        // Keeps an ID token from passing for a logout token.
        if self.nonce.is_some() {
            return Err("nonce present".to_owned());
        }
        let subject = self.subject.filter(|subject| !subject.is_empty());
        let session_id = self.sid.filter(|sid| !sid.is_empty());
        if subject.is_none() && session_id.is_none() {
            return Err("neither subject nor session".to_owned());
        }
        Ok(ProviderLogout {
            issuer: self.issuer,
            subject,
            session_id,
        })
    }
}
