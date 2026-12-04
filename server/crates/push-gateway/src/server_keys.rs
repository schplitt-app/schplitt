//! The keys Schplitt servers identify themselves with. The operator keeps
//! a file with one line per server, its name and the SHA-256 hash of its
//! key in hexadecimal; the keys themselves are only known to the servers:
//!
//! ```text
//! # name           sha256 of the key
//! schplitt-home    3f2a…
//! ```

use std::collections::HashMap;
use std::fmt::Write;

use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use ring::rand::{SecureRandom, SystemRandom};
use sha2::{Digest, Sha256};

#[derive(Debug, Default)]
pub struct ServerKeys {
    /// Server names by the hash of their key.
    names: HashMap<[u8; 32], String>,
}

#[derive(Debug, PartialEq, Eq, thiserror::Error)]
pub enum KeysFileError {
    #[error("line {0} is not a name and a SHA-256 hash in hexadecimal")]
    Line(usize),
    #[error("line {0} names a server twice or repeats a key")]
    Duplicate(usize),
}

impl ServerKeys {
    /// Reads a keys file; blank lines and lines starting with `#` are
    /// skipped.
    ///
    /// # Errors
    ///
    /// [`KeysFileError`] for the first line that does not fit.
    pub fn parse(text: &str) -> Result<Self, KeysFileError> {
        let mut names = HashMap::new();
        for (index, line) in text.lines().enumerate() {
            let number = index + 1;
            let line = line.trim();
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            let mut fields = line.split_whitespace();
            let (Some(name), Some(hash), None) = (fields.next(), fields.next(), fields.next())
            else {
                return Err(KeysFileError::Line(number));
            };
            let hash = parse_hash(hash).ok_or(KeysFileError::Line(number))?;
            if !is_name(name) {
                return Err(KeysFileError::Line(number));
            }
            if names.values().any(|known| known == name)
                || names.insert(hash, name.to_owned()).is_some()
            {
                return Err(KeysFileError::Duplicate(number));
            }
        }
        Ok(Self { names })
    }

    /// The name of the server with this key.
    #[must_use]
    pub fn identify(&self, key: &str) -> Option<&str> {
        let hash: [u8; 32] = Sha256::digest(key.as_bytes()).into();
        self.names.get(&hash).map(String::as_str)
    }

    #[must_use]
    pub fn len(&self) -> usize {
        self.names.len()
    }

    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.names.is_empty()
    }
}

/// A new random key for a server, and the line for the keys file.
///
/// # Errors
///
/// If `name` is not 1 to 64 letters, digits, `.`, `_` or `-`, or the
/// system has no randomness.
pub fn new_key(name: &str) -> Result<(String, String), &'static str> {
    if !is_name(name) {
        return Err("a server name has 1 to 64 letters, digits, '.', '_' or '-'");
    }
    let mut bytes = [0; 32];
    SystemRandom::new()
        .fill(&mut bytes)
        .map_err(|_| "the system has no randomness")?;
    let key = URL_SAFE_NO_PAD.encode(bytes);
    let hash = Sha256::digest(key.as_bytes());
    let hex = hash.iter().fold(String::new(), |mut hex, byte| {
        // Writing to a String cannot fail.
        let _ = write!(hex, "{byte:02x}");
        hex
    });
    Ok((key, format!("{name} {hex}")))
}

fn is_name(name: &str) -> bool {
    (1..=64).contains(&name.len())
        && name
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'.' | b'_' | b'-'))
}

fn parse_hash(hex: &str) -> Option<[u8; 32]> {
    if hex.len() != 64 || !hex.is_ascii() {
        return None;
    }
    let mut hash = [0; 32];
    for (byte, pair) in hash.iter_mut().zip(hex.as_bytes().chunks(2)) {
        *byte = u8::from_str_radix(std::str::from_utf8(pair).ok()?, 16).ok()?;
    }
    Some(hash)
}

#[cfg(test)]
mod tests;
