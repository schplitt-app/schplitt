use domain::{
    ChangeKind, DeviceId, GroupId, Notification, PaymentId, PushAddress, Subject, Transport,
    WebPushKeys,
};
use ring::agreement::{ECDH_P256, EphemeralPrivateKey};
use sqlx::types::Uuid;

use super::*;

#[test]
fn gone_subscriptions_are_unreachable() {
    assert_eq!(outcome(StatusCode::CREATED), PushOutcome::Sent);
    assert_eq!(outcome(StatusCode::NOT_FOUND), PushOutcome::Unreachable);
    assert_eq!(outcome(StatusCode::GONE), PushOutcome::Unreachable);
}

#[test]
fn only_what_may_succeed_later_is_worth_another_attempt() {
    for status in [
        StatusCode::BAD_REQUEST,
        StatusCode::UNAUTHORIZED,
        StatusCode::FORBIDDEN,
        StatusCode::PAYLOAD_TOO_LARGE,
    ] {
        assert_eq!(outcome(status), PushOutcome::Rejected);
    }
    for status in [
        StatusCode::TOO_MANY_REQUESTS,
        StatusCode::FOUND,
        StatusCode::SERVICE_UNAVAILABLE,
    ] {
        assert_eq!(outcome(status), PushOutcome::Failed);
    }
}

fn message(endpoint: &str) -> PushMessage {
    // A real key: encryption comes before the host's name is resolved.
    let rng = SystemRandom::new();
    let public = EphemeralPrivateKey::generate(&ECDH_P256, &rng)
        .unwrap()
        .compute_public_key()
        .unwrap();
    let keys = WebPushKeys::new(public.as_ref(), &[0; 16]).unwrap();
    PushMessage {
        device: DeviceId::from_uuid(Uuid::from_u128(1)),
        address: PushAddress::new(Transport::UnifiedPush, endpoint, Some(keys)).unwrap(),
        notification: Notification {
            group: GroupId::from_uuid(Uuid::from_u128(2)),
            subject: Subject::Payment(
                PaymentId::from_uuid(Uuid::from_u128(3)),
                ChangeKind::Created,
            ),
        },
    }
}

fn client() -> WebPushClient {
    let key = VapidKey::from_pkcs8(&VapidKey::generate().unwrap()).unwrap();
    WebPushClient::new(
        Arc::new(key),
        "https://schplitt.example".to_owned(),
        PublicResolver::default(),
    )
    .unwrap()
}

#[test]
fn only_an_https_server_url_is_a_contact() {
    let key = || Arc::new(VapidKey::from_pkcs8(&VapidKey::generate().unwrap()).unwrap());
    let subject = |url: &str| {
        WebPushClient::new(key(), url.to_owned(), PublicResolver::default())
            .unwrap()
            .subject
    };
    assert_eq!(
        subject("https://schplitt.example/").as_deref(),
        Some("https://schplitt.example/")
    );
    assert_eq!(subject("http://localhost:5173/"), None);
}

#[tokio::test]
async fn private_endpoints_are_never_contacted() {
    let client = client();
    for (endpoint, expected) in [
        ("https://127.0.0.1/up", PushOutcome::Rejected),
        ("https://[::1]/up", PushOutcome::Rejected),
        // The lookup of a name may go better next time.
        ("https://localhost/up", PushOutcome::Failed),
    ] {
        let message = message(endpoint);
        let error = client.try_send(&message).await.unwrap_err();
        let shown = format!("{error:?}");
        assert!(!shown.contains("/up"), "{shown}");
        assert!(
            matches!(error, WebPushError::PrivateAddress) || shown.contains("NoPublicAddress"),
            "{shown}"
        );
        assert_eq!(client.send(&[&message]).await, [expected]);
    }
}
