use ring::signature::{ECDSA_P256_SHA256_FIXED, UnparsedPublicKey};

use super::*;

fn decode(base64url: &str) -> Vec<u8> {
    URL_SAFE_NO_PAD.decode(base64url).unwrap()
}

#[test]
fn a_stored_key_keeps_its_public_key() {
    let document = VapidKey::generate().unwrap();
    let first = VapidKey::from_pkcs8(&document).unwrap();
    let again = VapidKey::from_pkcs8(&document).unwrap();
    assert_eq!(first.public_key(), again.public_key());
    let public = decode(&first.public_key());
    assert_eq!(public.len(), 65);
    assert_eq!(public[0], 4);
}

#[test]
fn keys_other_than_p256_pkcs8_are_refused() {
    assert!(matches!(
        VapidKey::from_pkcs8(&[1; 138]),
        Err(VapidKeyError::Rejected(_))
    ));
}

#[test]
fn the_authorization_carries_a_signed_token_and_the_public_key() {
    let key = VapidKey::from_pkcs8(&VapidKey::generate().unwrap()).unwrap();
    let now = DateTime::from_timestamp(1_800_000_000, 0).unwrap();

    let header = key
        .authorization(
            "https://push.example",
            Some("https://schplitt.example"),
            now,
        )
        .unwrap();

    let (token, public) = header
        .strip_prefix("vapid t=")
        .and_then(|rest| rest.split_once(", k="))
        .unwrap();
    assert_eq!(public, key.public_key());
    let (signing_input, signature) = token.rsplit_once('.').unwrap();
    UnparsedPublicKey::new(&ECDSA_P256_SHA256_FIXED, decode(public))
        .verify(signing_input.as_bytes(), &decode(signature))
        .unwrap();
    let (jose, claims) = signing_input.split_once('.').unwrap();
    assert_eq!(decode(jose), br#"{"typ":"JWT","alg":"ES256"}"#);
    let claims: serde_json::Value = serde_json::from_slice(&decode(claims)).unwrap();
    assert_eq!(
        claims,
        serde_json::json!({
            "aud": "https://push.example",
            "exp": 1_800_043_200,
            "sub": "https://schplitt.example",
        })
    );
}

#[test]
fn the_contact_may_be_left_out() {
    let key = VapidKey::from_pkcs8(&VapidKey::generate().unwrap()).unwrap();
    let now = DateTime::from_timestamp(1_800_000_000, 0).unwrap();
    let header = key
        .authorization("https://push.example", None, now)
        .unwrap();
    let claims = header
        .strip_prefix("vapid t=")
        .and_then(|rest| rest.split('.').nth(1))
        .unwrap();
    let claims: serde_json::Value = serde_json::from_slice(&decode(claims)).unwrap();
    assert_eq!(
        claims,
        serde_json::json!({"aud": "https://push.example", "exp": 1_800_043_200})
    );
}

#[test]
fn debug_shows_no_private_key() {
    let key = VapidKey::from_pkcs8(&VapidKey::generate().unwrap()).unwrap();
    let shown = format!("{key:?}");
    assert!(shown.contains(&key.public_key()));
    assert!(!shown.contains("pair"));
}
