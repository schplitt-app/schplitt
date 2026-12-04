//! Message encryption for Web Push (RFC 8291) with the `aes128gcm`
//! content coding (RFC 8188): one record, encrypted with a key that only
//! the device can derive from its public key and auth secret.

use domain::WebPushKeys;
use ring::aead::{AES_128_GCM, Aad, LessSafeKey, Nonce, UnboundKey};
use ring::agreement::{ECDH_P256, EphemeralPrivateKey, UnparsedPublicKey, agree_ephemeral};
use ring::error::Unspecified;
use ring::hkdf::{HKDF_SHA256, KeyType, Prk, Salt};
use ring::rand::{SecureRandom, SystemRandom};

/// The record size the header announces. Messages fit one record.
const RECORD_SIZE: u32 = 4096;

/// The largest message that fits one record: the record also holds the
/// padding delimiter and the 16-byte tag.
pub(super) const MAX_PLAINTEXT_BYTES: usize = RECORD_SIZE as usize - 17;

/// The message did not fit, or the device's public key is not a point on
/// the curve.
#[derive(Debug, thiserror::Error)]
#[error("cannot encrypt the Web Push message")]
pub(super) struct EncryptionError;

impl From<Unspecified> for EncryptionError {
    fn from(_: Unspecified) -> Self {
        Self
    }
}

/// Encrypts `plaintext` for the device with a new key pair and salt;
/// returns the body to send.
pub(super) fn encrypt(
    plaintext: &[u8],
    keys: &WebPushKeys,
    rng: &SystemRandom,
) -> Result<Vec<u8>, EncryptionError> {
    if plaintext.len() > MAX_PLAINTEXT_BYTES {
        return Err(EncryptionError);
    }
    let mut salt = [0; 16];
    rng.fill(&mut salt)?;
    let private_key = EphemeralPrivateKey::generate(&ECDH_P256, rng)?;
    let public_key = private_key.compute_public_key()?;
    let server_public: [u8; 65] = public_key
        .as_ref()
        .try_into()
        .map_err(|_| EncryptionError)?;
    agree_ephemeral(
        private_key,
        &UnparsedPublicKey::new(&ECDH_P256, keys.p256dh()),
        |shared_secret| {
            encrypt_with(&Inputs {
                shared_secret,
                server_public: &server_public,
                keys,
                salt: &salt,
                plaintext,
            })
        },
    )?
}

/// What encryption starts from; a test can choose all of it.
struct Inputs<'a> {
    /// The ECDH secret of the server's new key pair and the device's key.
    shared_secret: &'a [u8],
    /// The public key of the server's new key pair, uncompressed.
    server_public: &'a [u8; 65],
    keys: &'a WebPushKeys,
    salt: &'a [u8; 16],
    plaintext: &'a [u8],
}

/// RFC 8291, section 3.4, and RFC 8188, section 2.
fn encrypt_with(inputs: &Inputs<'_>) -> Result<Vec<u8>, EncryptionError> {
    let key_prk = Salt::new(HKDF_SHA256, inputs.keys.auth()).extract(inputs.shared_secret);
    let mut ikm = [0; 32];
    expand(
        &key_prk,
        &[
            b"WebPush: info\0",
            inputs.keys.p256dh(),
            inputs.server_public,
        ],
        &mut ikm,
    )?;
    let prk = Salt::new(HKDF_SHA256, inputs.salt).extract(&ikm);
    let mut cek = [0; 16];
    expand(&prk, &[b"Content-Encoding: aes128gcm\0"], &mut cek)?;
    let mut nonce = [0; 12];
    expand(&prk, &[b"Content-Encoding: nonce\0"], &mut nonce)?;

    let mut body = Vec::with_capacity(86 + inputs.plaintext.len() + 17);
    body.extend_from_slice(inputs.salt);
    body.extend_from_slice(&RECORD_SIZE.to_be_bytes());
    body.push(65);
    body.extend_from_slice(inputs.server_public);
    let mut record = Vec::with_capacity(inputs.plaintext.len() + 17);
    record.extend_from_slice(inputs.plaintext);
    // The delimiter of the last record; no padding follows.
    record.push(2);
    let key = LessSafeKey::new(UnboundKey::new(&AES_128_GCM, &cek)?);
    key.seal_in_place_append_tag(
        Nonce::assume_unique_for_key(nonce),
        Aad::empty(),
        &mut record,
    )?;
    body.extend_from_slice(&record);
    Ok(body)
}

/// HKDF output of `out.len()` bytes.
fn expand(prk: &Prk, info: &[&[u8]], out: &mut [u8]) -> Result<(), Unspecified> {
    struct Length(usize);
    impl KeyType for Length {
        fn len(&self) -> usize {
            self.0
        }
    }
    prk.expand(info, Length(out.len()))?.fill(out)
}

#[cfg(test)]
mod tests;
