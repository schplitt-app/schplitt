//! The server's key for Web Push (VAPID, RFC 8292). Push services may only
//! accept messages for a device that carry the key the device subscribed
//! with, so the key must never change: it is created once and stored in
//! the database (`PgVapidKeyRepository`).

use std::fmt;

use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use chrono::{DateTime, TimeDelta, Utc};
use ring::error::{KeyRejected, Unspecified};
use ring::rand::SystemRandom;
use ring::signature::{ECDSA_P256_SHA256_FIXED_SIGNING, EcdsaKeyPair, KeyPair};
use serde::Serialize;

/// How long a signed token is valid; RFC 8292 allows up to a day.
const TOKEN_LIFETIME: TimeDelta = TimeDelta::hours(12);

pub struct VapidKey {
    pair: EcdsaKeyPair,
    rng: SystemRandom,
}

impl fmt::Debug for VapidKey {
    /// Shows only the public key.
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("VapidKey")
            .field("public_key", &self.public_key())
            .finish_non_exhaustive()
    }
}

#[derive(Debug, thiserror::Error)]
pub enum VapidKeyError {
    #[error("cannot create a VAPID key")]
    Generate,
    #[error("the stored VAPID key is not a P-256 key: {0}")]
    Rejected(KeyRejected),
}

#[derive(Serialize)]
struct Claims<'a> {
    aud: &'a str,
    exp: i64,
    #[serde(skip_serializing_if = "Option::is_none")]
    sub: Option<&'a str>,
}

impl VapidKey {
    /// A new private key as a PKCS#8 document, to store.
    ///
    /// # Errors
    ///
    /// [`VapidKeyError::Generate`] if the system has no randomness.
    pub fn generate() -> Result<Vec<u8>, VapidKeyError> {
        let document =
            EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &SystemRandom::new())
                .map_err(|Unspecified| VapidKeyError::Generate)?;
        Ok(document.as_ref().to_vec())
    }

    /// The key stored as a PKCS#8 document.
    ///
    /// # Errors
    ///
    /// [`VapidKeyError::Rejected`] unless it is a P-256 key.
    pub fn from_pkcs8(document: &[u8]) -> Result<Self, VapidKeyError> {
        let rng = SystemRandom::new();
        let pair = EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, document, &rng)
            .map_err(VapidKeyError::Rejected)?;
        Ok(Self { pair, rng })
    }

    /// The public key, an uncompressed P-256 point in base64url without
    /// padding, as apps hand it to their UnifiedPush distributor.
    #[must_use]
    pub fn public_key(&self) -> String {
        URL_SAFE_NO_PAD.encode(self.pair.public_key())
    }

    /// The `Authorization` header for a message to a push service:
    /// `audience` is the origin of the endpoint, `subject` a contact for
    /// the push service's operator (an `https:` or `mailto:` URL); RFC 8292
    /// recommends one but does not require it.
    pub(super) fn authorization(
        &self,
        audience: &str,
        subject: Option<&str>,
        now: DateTime<Utc>,
    ) -> Result<String, Unspecified> {
        let header = URL_SAFE_NO_PAD.encode(br#"{"typ":"JWT","alg":"ES256"}"#);
        let claims = serde_json::to_vec(&Claims {
            aud: audience,
            exp: (now + TOKEN_LIFETIME).timestamp(),
            sub: subject,
        })
        .map_err(|_| Unspecified)?;
        let signing_input = format!("{header}.{}", URL_SAFE_NO_PAD.encode(claims));
        let signature = self.pair.sign(&self.rng, signing_input.as_bytes())?;
        Ok(format!(
            "vapid t={signing_input}.{}, k={}",
            URL_SAFE_NO_PAD.encode(signature),
            self.public_key()
        ))
    }
}

#[cfg(test)]
mod tests;
