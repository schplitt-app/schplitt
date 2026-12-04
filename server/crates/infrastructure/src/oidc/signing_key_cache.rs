//! The provider's signing keys: fetched from its JWKS, cached, refreshed
//! when they get old or a token names an unknown key.

use std::collections::HashMap;
use std::time::{Duration, Instant};

use application::ports::AuthError;
use jsonwebtoken::jwk::{AlgorithmParameters, EllipticCurve, Jwk, KeyAlgorithm, PublicKeyUse};
use jsonwebtoken::{Algorithm, DecodingKey};
use serde::Deserialize;
use tokio::sync::{Mutex, RwLock};

use super::discovery::{discover, get_json, http_client};

/// Keys are fetched again after this long, so a key the provider has removed
/// (for example after a leak) stops being accepted.
const MAX_KEY_AGE: Duration = Duration::from_mins(10);
/// Keys are fetched at most this often, successful or not, so neither
/// garbage tokens nor an outage make the server hammer the provider.
const MIN_REFRESH_INTERVAL: Duration = Duration::from_secs(30);

pub(super) struct SigningKeyCache {
    issuer: String,
    http: reqwest::Client,
    keys: RwLock<Keys>,
    /// Serialises refreshes; waiting requests then find the new keys.
    refresh: Mutex<()>,
    pub(super) max_key_age: Duration,
    pub(super) min_refresh_interval: Duration,
}

#[derive(Default)]
struct Keys {
    by_id: HashMap<String, SigningKey>,
    /// Last successful fetch.
    fetched_at: Option<Instant>,
    /// Last fetch, successful or not.
    attempted_at: Option<Instant>,
}

/// Keys are parsed one by one, so a key type we do not know cannot break
/// the whole set.
#[derive(Deserialize)]
struct RawKeySet {
    keys: Vec<serde_json::Value>,
}

impl SigningKeyCache {
    /// Nothing is fetched yet; that happens on first use.
    pub(super) fn new(issuer: String) -> Result<Self, reqwest::Error> {
        Ok(Self {
            issuer,
            http: http_client()?,
            keys: RwLock::default(),
            refresh: Mutex::new(()),
            max_key_age: MAX_KEY_AGE,
            min_refresh_interval: MIN_REFRESH_INTERVAL,
        })
    }

    /// The key for `kid`, refreshing the key set when it is old or does not
    /// know the key. Only a fresh key set that lacks the key makes the token
    /// invalid; otherwise the caller is asked to retry (the key may have
    /// been rotated in moments ago, or the provider may be down).
    pub(super) async fn key(&self, kid: &str) -> Result<SigningKey, AuthError> {
        if let Some(key) = self.fresh_key(kid).await {
            return Ok(key);
        }
        let _refreshing = self.refresh.lock().await;
        if let Some(key) = self.fresh_key(kid).await {
            return Ok(key);
        }

        let throttled = self
            .keys
            .read()
            .await
            .attempted_at
            .is_some_and(|at| at.elapsed() < self.min_refresh_interval);
        let mut refreshed = false;
        if !throttled {
            let result = self.fetch().await;
            let mut keys = self.keys.write().await;
            keys.attempted_at = Some(Instant::now());
            match result {
                Ok(by_id) => {
                    keys.by_id = by_id;
                    keys.fetched_at = keys.attempted_at;
                    refreshed = true;
                }
                Err(error) => tracing::warn!(%error, "cannot refresh the signing keys"),
            }
        }

        let keys = self.keys.read().await;
        match keys.by_id.get(kid) {
            // Possibly stale while the provider is down; refusing everyone
            // would be worse.
            Some(key) => Ok(key.clone()),
            None if refreshed => Err(AuthError::InvalidToken(
                "signed with an unknown key".to_owned(),
            )),
            None => Err(AuthError::ProviderUnavailable(
                "signing key not known yet".to_owned(),
            )),
        }
    }

    async fn fresh_key(&self, kid: &str) -> Option<SigningKey> {
        let keys = self.keys.read().await;
        let fresh = keys
            .fetched_at
            .is_some_and(|at| at.elapsed() < self.max_key_age);
        fresh.then(|| keys.by_id.get(kid).cloned()).flatten()
    }

    async fn fetch(&self) -> Result<HashMap<String, SigningKey>, AuthError> {
        let discovery = discover(&self.http, &self.issuer)
            .await
            .map_err(AuthError::ProviderUnavailable)?;
        let key_set: RawKeySet = get_json(&self.http, &discovery.jwks_uri)
            .await
            .map_err(AuthError::ProviderUnavailable)?;
        Ok(key_set
            .keys
            .into_iter()
            .filter_map(|value| serde_json::from_value::<Jwk>(value).ok())
            .filter_map(|jwk| signing_key(&jwk))
            .collect())
    }
}

/// A key of the provider with the algorithms a token signed with it may
/// name: one family per key, so that a token cannot make an RSA key verify
/// an HMAC or an EC signature (ADR 0002).
#[derive(Clone)]
pub(super) struct SigningKey {
    pub(super) key: DecodingKey,
    pub(super) algorithms: Vec<Algorithm>,
}

/// The asymmetric algorithms Schplitt accepts (ADR 0002), by key type.
fn algorithms_for(jwk: &Jwk) -> Vec<Algorithm> {
    match &jwk.algorithm {
        AlgorithmParameters::RSA(_) => vec![Algorithm::RS256, Algorithm::RS384, Algorithm::RS512],
        AlgorithmParameters::EllipticCurve(params) => match params.curve {
            EllipticCurve::P256 => vec![Algorithm::ES256],
            EllipticCurve::P384 => vec![Algorithm::ES384],
            _ => Vec::new(),
        },
        AlgorithmParameters::OctetKeyPair(params) if params.curve == EllipticCurve::Ed25519 => {
            vec![Algorithm::EdDSA]
        }
        _ => Vec::new(),
    }
}

/// The `alg` a key names, as a signing algorithm.
fn named_algorithm(algorithm: KeyAlgorithm) -> Option<Algorithm> {
    Some(match algorithm {
        KeyAlgorithm::RS256 => Algorithm::RS256,
        KeyAlgorithm::RS384 => Algorithm::RS384,
        KeyAlgorithm::RS512 => Algorithm::RS512,
        KeyAlgorithm::ES256 => Algorithm::ES256,
        KeyAlgorithm::ES384 => Algorithm::ES384,
        KeyAlgorithm::EdDSA => Algorithm::EdDSA,
        _ => return None,
    })
}

/// A signing key of a type Schplitt accepts, keyed by its ID. A key that
/// names its algorithm is used only with that one.
pub(super) fn signing_key(jwk: &Jwk) -> Option<(String, SigningKey)> {
    let common = &jwk.common;
    let for_signing = common
        .public_key_use
        .as_ref()
        .is_none_or(|key_use| *key_use == PublicKeyUse::Signature);
    let mut algorithms = algorithms_for(jwk);
    if let Some(named) = common.key_algorithm {
        let named = named_algorithm(named);
        algorithms.retain(|algorithm| Some(*algorithm) == named);
    }
    if !for_signing || algorithms.is_empty() {
        return None;
    }
    let kid = common.key_id.clone()?;
    // A key that looks usable but is refused would otherwise vanish and
    // make every sign-in with it fail without a trace.
    match DecodingKey::from_jwk(jwk) {
        Ok(key) => Some((kid, SigningKey { key, algorithms })),
        Err(error) => {
            tracing::warn!(%error, kid, "ignoring a signing key of the identity provider");
            None
        }
    }
}
