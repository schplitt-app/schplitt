use ring::signature::{
    ECDSA_P256_SHA256_FIXED, KeyPair, RSA_PKCS1_2048_8192_SHA256, UnparsedPublicKey,
};
use rsa::pkcs1::EncodeRsaPublicKey;
use rsa::pkcs8::{EncodePrivateKey, LineEnding};

use super::*;

fn decode(base64url: &str) -> Vec<u8> {
    URL_SAFE_NO_PAD.decode(base64url).unwrap()
}

/// A PEM document of the PKCS#8 bytes.
fn pem(der: &[u8]) -> String {
    let body = STANDARD.encode(der);
    let lines: Vec<&str> = body
        .as_bytes()
        .chunks(64)
        .map(|line| std::str::from_utf8(line).unwrap())
        .collect();
    format!(
        "-----BEGIN PRIVATE KEY-----\n{}\n-----END PRIVATE KEY-----\n",
        lines.join("\n")
    )
}

/// Splits a token into its header, claims and the signed input with the
/// signature.
fn parts(token: &str) -> (serde_json::Value, serde_json::Value, String, Vec<u8>) {
    let (input, signature) = token.rsplit_once('.').unwrap();
    let (header, claims) = input.split_once('.').unwrap();
    (
        serde_json::from_slice(&decode(header)).unwrap(),
        serde_json::from_slice(&decode(claims)).unwrap(),
        input.to_owned(),
        decode(signature),
    )
}

#[test]
fn signs_with_an_rsa_key_as_google_issues_them() {
    let private = rsa::PrivateKey::new(&mut getrandom::SysRng, 2048).unwrap();
    let pem = private.to_pkcs8_pem(LineEnding::LF).unwrap();
    let key = SigningKey::rs256(&pem).unwrap();

    let token = key
        .sign(None, &serde_json::json!({"iss": "gateway@example.iam"}))
        .unwrap();

    let (header, claims, input, signature) = parts(&token);
    assert_eq!(header, serde_json::json!({"alg": "RS256", "typ": "JWT"}));
    assert_eq!(claims["iss"], "gateway@example.iam");
    let public = private.to_public_key().to_pkcs1_der().unwrap();
    UnparsedPublicKey::new(&RSA_PKCS1_2048_8192_SHA256, public.as_bytes())
        .verify(input.as_bytes(), &signature)
        .unwrap();
}

#[test]
fn signs_with_a_p256_key_as_apple_issues_them() {
    let rng = SystemRandom::new();
    let document = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &rng).unwrap();
    let pair = EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, document.as_ref(), &rng)
        .unwrap();
    let key = SigningKey::es256(&pem(document.as_ref())).unwrap();

    let token = key
        .sign(
            Some("ABC123DEFG"),
            &serde_json::json!({"iss": "TEAM123456"}),
        )
        .unwrap();

    let (header, _, input, signature) = parts(&token);
    assert_eq!(
        header,
        serde_json::json!({"alg": "ES256", "typ": "JWT", "kid": "ABC123DEFG"})
    );
    assert_eq!(signature.len(), 64);
    UnparsedPublicKey::new(&ECDSA_P256_SHA256_FIXED, pair.public_key().as_ref())
        .verify(input.as_bytes(), &signature)
        .unwrap();
}

#[test]
fn keys_of_the_wrong_kind_or_form_are_refused() {
    let rng = SystemRandom::new();
    let p256 = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &rng).unwrap();
    assert!(matches!(
        SigningKey::rs256(&pem(p256.as_ref())),
        Err(KeyError::Rejected { .. })
    ));
    assert!(matches!(SigningKey::es256("no key"), Err(KeyError::Pem)));
    assert!(matches!(
        SigningKey::es256("-----BEGIN PRIVATE KEY-----\n!!\n-----END PRIVATE KEY-----"),
        Err(KeyError::Pem)
    ));
}

#[test]
fn debug_shows_only_the_algorithm() {
    let rng = SystemRandom::new();
    let document = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &rng).unwrap();
    let key = SigningKey::es256(&pem(document.as_ref())).unwrap();
    assert_eq!(
        format!("{key:?}"),
        "SigningKey { algorithm: \"ES256\", .. }"
    );
}
