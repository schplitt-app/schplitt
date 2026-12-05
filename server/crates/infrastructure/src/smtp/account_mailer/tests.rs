use domain::{Currency, UserId};
use uuid::Uuid;

use super::*;

fn ada(locale: &str) -> User {
    User {
        id: UserId::from_uuid(Uuid::from_u128(1)),
        display_name: "Ada".to_owned(),
        email: Some("ada@example.org".to_owned()),
        locale: locale.to_owned(),
        default_currency: Currency::from_code("EUR").unwrap(),
        approved: false,
    }
}

#[test]
fn the_admins_get_the_link_to_the_waiting_accounts() {
    let mail = waiting_mail(&ada("en"), "https://schplitt.example");

    assert!(mail.body.contains("Ada <ada@example.org> hat sich"));
    assert!(
        mail.body
            .contains("https://schplitt.example/admin/accounts\n")
    );
}

#[test]
fn users_hear_in_their_language() {
    let german = approved_mail(&ada("de-AT"), "https://schplitt.example");
    assert_eq!(german.subject, "Dein Schplitt-Konto ist freigeschaltet");
    assert!(german.body.starts_with("Hallo Ada,"));
    assert!(german.body.contains("https://schplitt.example\n"));

    let english = rejected_mail(&ada("en-GB"));
    assert_eq!(english.subject, "Your Schplitt account was not approved");
}

#[test]
fn refuses_a_sender_that_is_no_address() {
    let config = SmtpConfig {
        host: "smtp.example.org".to_owned(),
        port: 587,
        security: SmtpSecurity::StartTls,
        credentials: None,
        from: "not an address".to_owned(),
        public_url: "https://schplitt.example/".to_owned(),
    };

    assert!(matches!(
        SmtpAccountMailer::new(config),
        Err(SmtpSetupError::InvalidFrom(_))
    ));
}

#[test]
fn takes_a_sender_with_a_name() {
    let config = SmtpConfig {
        host: "smtp.example.org".to_owned(),
        port: 587,
        security: SmtpSecurity::StartTls,
        credentials: Some(("user".to_owned(), "secret".to_owned())),
        from: "Schplitt <noreply@example.org>".to_owned(),
        public_url: "https://schplitt.example/".to_owned(),
    };

    let mailer = SmtpAccountMailer::new(config).unwrap();
    assert_eq!(mailer.public_url, "https://schplitt.example");
}
