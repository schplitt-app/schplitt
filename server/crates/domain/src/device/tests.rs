//! Unit tests for devices and their push addresses.

use super::*;

fn keys() -> WebPushKeys {
    let mut p256dh = [7; 65];
    p256dh[0] = 4;
    WebPushKeys::new(&p256dh, &[1; 16]).unwrap()
}

#[test]
fn web_push_keys_are_an_uncompressed_point_and_a_secret() {
    let mut p256dh = [7; 65];
    p256dh[0] = 4;
    let keys = WebPushKeys::new(&p256dh, &[1; 16]).unwrap();
    assert_eq!(keys.p256dh(), &p256dh);
    assert_eq!(keys.auth(), &[1; 16]);

    for (p256dh, auth) in [
        (&p256dh[..64], &[1; 16][..]),
        (&p256dh[..], &[1; 15][..]),
        (&[2; 65][..], &[1; 16][..]),
    ] {
        assert_eq!(
            WebPushKeys::new(p256dh, auth),
            Err(PushAddressError::InvalidKeys)
        );
    }
}

#[test]
fn fcm_tokens_are_printable_ascii() {
    let token = "fGcm:APA91b-x_y";
    let address = PushAddress::new(Transport::Fcm, token, None).unwrap();
    assert_eq!(address.transport(), Transport::Fcm);
    assert_eq!(address.token(), token);
    assert_eq!(address.web_push_keys(), None);

    let too_long = "a".repeat(MAX_PUSH_TOKEN_CHARS + 1);
    for token in ["", "with space", "ümlaut", "line\nbreak", &too_long] {
        assert_eq!(
            PushAddress::new(Transport::Fcm, token, None),
            Err(PushAddressError::InvalidToken),
            "{token}"
        );
    }
    assert!(PushAddress::new(Transport::Fcm, &"a".repeat(MAX_PUSH_TOKEN_CHARS), None).is_ok());
}

#[test]
fn apns_tokens_are_hexadecimal_in_lower_case() {
    let token = "A1b2".repeat(16);
    for transport in [Transport::Apns, Transport::ApnsSandbox] {
        let address = PushAddress::new(transport, &token, None).unwrap();
        assert_eq!(address.token(), "a1b2".repeat(16));
        assert_eq!(
            PushAddress::new(transport, "fGcm:APA91b", None),
            Err(PushAddressError::InvalidToken)
        );
        assert_eq!(
            PushAddress::new(transport, "", None),
            Err(PushAddressError::InvalidToken)
        );
    }
}

#[test]
fn unifiedpush_endpoints_are_https_urls_with_keys() {
    let endpoint = "https://ntfy.example/upAbc?up=1";
    let address = PushAddress::new(Transport::UnifiedPush, endpoint, Some(keys())).unwrap();
    assert_eq!(address.token(), endpoint);
    assert_eq!(address.web_push_keys(), Some(&keys()));
    // One endpoint has one spelling.
    let shouting = PushAddress::new(Transport::UnifiedPush, "HTTPS://NTFY.Example", Some(keys()));
    assert_eq!(shouting.unwrap().token(), "https://ntfy.example/");

    for endpoint in [
        "http://ntfy.example/upAbc",
        "https://user:secret@ntfy.example/upAbc",
        "https://ntfy.example/upAbc#part",
        "file:///etc/passwd",
        "ntfy.example/upAbc",
        " https://ntfy.example/upAbc",
        "https://ntfy.example/upAbc\n",
        "https://ntfy.example/up\tAbc",
        "",
    ] {
        assert_eq!(
            PushAddress::new(Transport::UnifiedPush, endpoint, Some(keys())),
            Err(PushAddressError::InvalidEndpoint),
            "{endpoint}"
        );
    }
}

#[test]
fn only_unifiedpush_has_web_push_keys() {
    assert_eq!(
        PushAddress::new(Transport::UnifiedPush, "https://ntfy.example/up", None),
        Err(PushAddressError::KeysMismatch)
    );
    assert_eq!(
        PushAddress::new(Transport::Fcm, "token", Some(keys())),
        Err(PushAddressError::KeysMismatch)
    );
}

#[test]
fn every_kind_of_event_is_on_at_first() {
    let settings = NotificationSettings::default();
    assert!(settings.new_expenses && settings.changed_expenses && settings.payments);
}
