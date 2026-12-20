//! Unit tests for the `IdentifyUser` use case with a fake repository.

use std::sync::Mutex;

use async_trait::async_trait;
use domain::{Currency, UserId};
use uuid::Uuid;

use super::*;
use crate::ports::UpsertedUser;
use crate::testing::{AccountMail, RecordingAccountMailer};

/// Records the profile it receives and echoes it back as a user, created
/// unless `existing` is set; none at all if `declined` is.
#[derive(Default)]
struct RecordingRepository {
    received: Mutex<Option<NewUser>>,
    existing: bool,
    declined: bool,
}

#[async_trait]
impl UserRepository for RecordingRepository {
    async fn upsert_by_identity(
        &self,
        user: &NewUser,
    ) -> Result<Option<UpsertedUser>, RepositoryError> {
        *self.received.lock().unwrap() = Some(user.clone());
        if self.declined {
            return Ok(None);
        }
        Ok(Some(UpsertedUser {
            user: User {
                id: UserId::from_uuid(Uuid::from_u128(7)),
                display_name: user.display_name.clone(),
                email: user.email.clone(),
                locale: user.locale.clone(),
                default_currency: Currency::from_code("EUR").unwrap(),
                approved: user.approved,
            },
            created: !self.existing,
        }))
    }
}

fn identify(
    repository: &Arc<RecordingRepository>,
    approval: AccountApproval,
) -> (IdentifyUser, Arc<RecordingAccountMailer>) {
    let mailer = Arc::new(RecordingAccountMailer::default());
    (
        IdentifyUser::new(repository.clone(), approval, mailer.clone()),
        mailer,
    )
}

fn approval_required() -> AccountApproval {
    AccountApproval::new(true, ["admin@example.com".to_owned()])
}

fn identity() -> VerifiedIdentity {
    VerifiedIdentity {
        issuer: "https://auth.example/realms/schplitt".to_owned(),
        subject: "f1e2d3".to_owned(),
        email: Some("alice@example.com".to_owned()),
        name: Some("Alice Example".to_owned()),
        preferred_username: Some("alice@example.com".to_owned()),
        locale: Some("de".to_owned()),
        authenticated_at: None,
    }
}

async fn profile_for(identity: &VerifiedIdentity) -> NewUser {
    let repository = Arc::new(RecordingRepository::default());
    let (identify_user, _) = identify(&repository, AccountApproval::default());
    identify_user.execute(identity).await.unwrap();
    repository.received.lock().unwrap().clone().unwrap()
}

#[tokio::test]
async fn passes_identity_and_profile_to_the_repository() {
    let profile = profile_for(&identity()).await;
    assert_eq!(
        profile,
        NewUser {
            issuer: "https://auth.example/realms/schplitt".to_owned(),
            subject: "f1e2d3".to_owned(),
            display_name: "Alice Example".to_owned(),
            email: Some("alice@example.com".to_owned()),
            locale: "de".to_owned(),
            approved: true,
        }
    );
}

#[tokio::test]
async fn new_accounts_wait_and_the_admins_hear_of_them() {
    let repository = Arc::new(RecordingRepository::default());
    let (identify_user, mailer) = identify(&repository, approval_required());

    let user = identify_user.execute(&identity()).await.unwrap().unwrap();

    assert!(!user.approved);
    assert_eq!(
        mailer.sent(),
        [AccountMail::Waiting {
            admins: vec!["admin@example.com".to_owned()],
            user: user.id,
        }]
    );
}

#[tokio::test]
async fn the_admins_hear_of_an_account_only_once() {
    let repository = Arc::new(RecordingRepository {
        existing: true,
        ..RecordingRepository::default()
    });
    let (identify_user, mailer) = identify(&repository, approval_required());

    identify_user.execute(&identity()).await.unwrap();

    assert_eq!(mailer.sent(), []);
}

#[tokio::test]
async fn admins_need_no_approval() {
    let repository = Arc::new(RecordingRepository::default());
    let (identify_user, mailer) = identify(&repository, approval_required());
    let mut admin = identity();
    admin.email = Some("Admin@Example.com".to_owned());

    let user = identify_user.execute(&admin).await.unwrap().unwrap();

    assert!(user.approved);
    assert_eq!(mailer.sent(), []);
}

#[test]
fn display_name_falls_back_to_user_name_then_placeholder() {
    let mut identity = identity();
    identity.name = Some("   ".to_owned());
    assert_eq!(display_name(&identity), "alice@example.com");
    identity.preferred_username = None;
    assert_eq!(display_name(&identity), FALLBACK_DISPLAY_NAME);
}

#[test]
fn display_name_is_cut_to_the_database_limit() {
    let mut identity = identity();
    identity.name = Some("ä".repeat(150));
    assert_eq!(display_name(&identity).chars().count(), MAX_NAME_CHARS);
}

#[test]
fn display_name_drops_control_and_text_direction_characters() {
    let mut identity = identity();
    identity.name = Some("Ali\u{0}ce\n".to_owned());
    assert_eq!(display_name(&identity), "Alice");
    identity.name = Some("\u{202E}Alice\u{2069}".to_owned());
    assert_eq!(display_name(&identity), "Alice");
    identity.name = Some("\u{0}\u{7}".to_owned());
    assert_eq!(display_name(&identity), "alice@example.com");
}

#[test]
fn drops_emails_the_database_cannot_store() {
    assert_eq!(
        email(Some("a@example.com")).as_deref(),
        Some("a@example.com")
    );
    let long = format!("{}@example.com", "a".repeat(250));
    assert_eq!(email(Some(&long)), None);
    assert_eq!(email(Some("a\u{0}@example.com")), None);
    assert_eq!(email(None), None);
}

#[test]
fn normalises_locales() {
    assert_eq!(locale(Some("de")), "de");
    assert_eq!(locale(Some("DE")), "de");
    assert_eq!(locale(Some("de_de")), "de-DE");
    assert_eq!(locale(Some("en-GB")), "en-GB");
    assert_eq!(locale(Some("pt-419")), "pt");
    assert_eq!(locale(Some("zh-Hant-TW")), "en");
    assert_eq!(locale(Some("german")), "en");
    assert_eq!(locale(Some("")), "en");
    assert_eq!(locale(None), "en");
}

#[tokio::test]
async fn a_declined_identity_gets_no_user() {
    let repository = Arc::new(RecordingRepository {
        declined: true,
        ..RecordingRepository::default()
    });
    let (identify_user, mailer) = identify(&repository, approval_required());

    assert_eq!(identify_user.execute(&identity()).await.unwrap(), None);
    assert_eq!(mailer.sent(), []);
}
