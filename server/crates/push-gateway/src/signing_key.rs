//! Keys that sign JSON Web Tokens (RFC 7519): Google's service account
//! key (RS256) for FCM and Apple's `.p8` key (ES256) for APNs. Both come
//! as PKCS#8 in PEM.

use std::fmt;

use base64::Engine;
use base64::engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD};
use ring::rand::SystemRandom;
use ring::signature::{
    ECDSA_P256_SHA256_FIXED_SIGNING, EcdsaKeyPair, RSA_PKCS1_SHA256, RsaKeyPair,
};
use serde::Serialize;

pub struct SigningKey {
    pair: KeyPair,
    rng: SystemRandom,
}

enum KeyPair {
    Rs256(RsaKeyPair),
    Es256(EcdsaKeyPair),
}

impl fmt::Debug for SigningKey {
    /// Shows only the algorithm.
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let algorithm = match self.pair {
            KeyPair::Rs256(_) => "RS256",
            KeyPair::Es256(_) => "ES256",
        };
        f.debug_struct("SigningKey")
            .field("algorithm", &algorithm)
            .finish_non_exhaustive()
    }
}

#[derive(Debug, thiserror::Error)]
pub enum KeyError {
    #[error("not a PEM document with a PRIVATE KEY")]
    Pem,
    #[error("not a {expected} key in PKCS#8: {reason}")]
    Rejected {
        expected: &'static str,
        reason: ring::error::KeyRejected,
    },
}

#[derive(Debug, thiserror::Error)]
#[error("cannot sign the token")]
pub struct SigningError;

impl SigningKey {
    /// An RSA key, such as `private_key` of a Google service account.
    ///
    /// # Errors
    ///
    /// [`KeyError`] unless it is an RSA key in PKCS#8 PEM.
    pub fn rs256(pem: &str) -> Result<Self, KeyError> {
        let pair = RsaKeyPair::from_pkcs8(&der(pem)?).map_err(|reason| KeyError::Rejected {
            expected: "RSA",
            reason,
        })?;
        Ok(Self {
            pair: KeyPair::Rs256(pair),
            rng: SystemRandom::new(),
        })
    }

    /// A P-256 key, such as Apple's `.p8` file.
    ///
    /// # Errors
    ///
    /// [`KeyError`] unless it is a P-256 key in PKCS#8 PEM with its public
    /// key, as Apple issues them.
    pub fn es256(pem: &str) -> Result<Self, KeyError> {
        let rng = SystemRandom::new();
        let pair = EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &der(pem)?, &rng)
            .map_err(|reason| KeyError::Rejected {
                expected: "P-256",
                reason,
            })?;
        Ok(Self {
            pair: KeyPair::Es256(pair),
            rng,
        })
    }

    /// A signed token; `key_id` goes into the header as `kid`.
    ///
    /// # Errors
    ///
    /// [`SigningError`] if the claims cannot be written or signing fails.
    pub fn sign(
        &self,
        key_id: Option<&str>,
        claims: &impl Serialize,
    ) -> Result<String, SigningError> {
        #[derive(Serialize)]
        struct Header<'a> {
            alg: &'static str,
            typ: &'static str,
            #[serde(skip_serializing_if = "Option::is_none")]
            kid: Option<&'a str>,
        }
        let alg = match self.pair {
            KeyPair::Rs256(_) => "RS256",
            KeyPair::Es256(_) => "ES256",
        };
        let header = serde_json::to_vec(&Header {
            alg,
            typ: "JWT",
            kid: key_id,
        })
        .map_err(|_| SigningError)?;
        let claims = serde_json::to_vec(claims).map_err(|_| SigningError)?;
        let signing_input = format!(
            "{}.{}",
            URL_SAFE_NO_PAD.encode(header),
            URL_SAFE_NO_PAD.encode(claims)
        );
        let signature = match &self.pair {
            KeyPair::Rs256(pair) => {
                let mut signature = vec![0; pair.public().modulus_len()];
                pair.sign(
                    &RSA_PKCS1_SHA256,
                    &self.rng,
                    signing_input.as_bytes(),
                    &mut signature,
                )
                .map_err(|_| SigningError)?;
                signature
            }
            KeyPair::Es256(pair) => pair
                .sign(&self.rng, signing_input.as_bytes())
                .map_err(|_| SigningError)?
                .as_ref()
                .to_vec(),
        };
        Ok(format!(
            "{signing_input}.{}",
            URL_SAFE_NO_PAD.encode(signature)
        ))
    }
}

/// The DER bytes of the first `PRIVATE KEY` block.
fn der(pem: &str) -> Result<Vec<u8>, KeyError> {
    let body = pem
        .split("-----BEGIN PRIVATE KEY-----")
        .nth(1)
        .and_then(|rest| rest.split("-----END PRIVATE KEY-----").next())
        .ok_or(KeyError::Pem)?;
    let base64: String = body.split_whitespace().collect();
    STANDARD.decode(base64).map_err(|_| KeyError::Pem)
}

#[cfg(test)]
mod tests;
