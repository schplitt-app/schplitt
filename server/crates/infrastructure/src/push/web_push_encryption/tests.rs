use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;

use super::*;

fn decode(base64url: &str) -> Vec<u8> {
    let compact: String = base64url.split_whitespace().collect();
    URL_SAFE_NO_PAD.decode(compact).unwrap()
}

/// The example of RFC 8291, section 5, with the values of appendix A.
#[test]
fn encrypts_the_example_of_rfc_8291() {
    let keys = WebPushKeys::new(
        &decode(
            "BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcx
             aOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4",
        ),
        &decode("BTBZMqHH6r4Tts7J_aSIgg"),
    )
    .unwrap();
    let server_public: [u8; 65] = decode(
        "BP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIg
         Dll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A8",
    )
    .try_into()
    .unwrap();
    let salt: [u8; 16] = decode("DGv6ra1nlYgDCS1FRnbzlw").try_into().unwrap();

    let body = encrypt_with(&Inputs {
        shared_secret: &decode("kyrL1jIIOHEzg3sM2ZWRHDRB62YACZhhSlknJ672kSs"),
        server_public: &server_public,
        keys: &keys,
        salt: &salt,
        plaintext: b"When I grow up, I want to be a watermelon",
    })
    .unwrap();

    let expected = decode(
        "DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z 9KsN6nGRTbVYI_c7VJSPQTBtkgcy27ml
         mlMoZIIgDll6e3vCYLocInmYWAmS6Tlz AC8wEqKK6PBru3jl7A8",
    );
    let ciphertext = decode(
        "8pfeW0KbunFT06SuDKoJH9Ql87S1QUrd irN6GcG7sFz1y1sqLgVi1VhjVkHsUoEs
         bI_0LpXMuGvnzQ",
    );
    assert_eq!(body[..86], expected[..]);
    assert_eq!(body[86..], ciphertext[..]);
}

/// A real device key: the public key of the example.
fn example_keys() -> WebPushKeys {
    WebPushKeys::new(
        &decode(
            "BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcx
             aOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4",
        ),
        &[7; 16],
    )
    .unwrap()
}

#[test]
fn every_message_gets_its_own_salt_and_key() {
    let rng = SystemRandom::new();
    let first = encrypt(b"{}", &example_keys(), &rng).unwrap();
    let second = encrypt(b"{}", &example_keys(), &rng).unwrap();
    assert_eq!(first.len(), 86 + 2 + 17);
    assert_ne!(first[..16], second[..16]);
    assert_ne!(first[21..86], second[21..86]);
}

#[test]
fn a_message_must_fit_one_record() {
    let rng = SystemRandom::new();
    assert!(encrypt(&[b'x'; MAX_PLAINTEXT_BYTES], &example_keys(), &rng).is_ok());
    assert!(encrypt(&[b'x'; MAX_PLAINTEXT_BYTES + 1], &example_keys(), &rng).is_err());
}

#[test]
fn a_device_key_off_the_curve_is_refused() {
    let mut point = [0; 65];
    point[0] = 4;
    let keys = WebPushKeys::new(&point, &[7; 16]).unwrap();
    assert!(encrypt(b"{}", &keys, &SystemRandom::new()).is_err());
}
