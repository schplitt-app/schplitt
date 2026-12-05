//! `PgUserRepository` against `PostgreSQL`.

use super::*;
use crate::postgres::MIGRATOR;

fn alice() -> NewUser {
    NewUser {
        issuer: "https://auth.example/realms/schplitt".to_owned(),
        subject: "alice".to_owned(),
        display_name: "Alice".to_owned(),
        email: None,
        locale: "de".to_owned(),
        approved: true,
    }
}

async fn upsert(repository: &PgUserRepository, user: &NewUser) -> User {
    repository
        .upsert_by_identity(user)
        .await
        .unwrap()
        .unwrap()
        .user
}

/// Row version markers: `xmin` changes on every write, `xmax` is set
/// when the row is locked or updated.
async fn row_markers(pool: &PgPool, id: UserId) -> (String, String) {
    sqlx::query_as("SELECT xmin::text, xmax::text FROM users WHERE id = $1")
        .bind(id.as_uuid())
        .fetch_one(pool)
        .await
        .unwrap()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn creates_a_user_on_first_sight(pool: PgPool) {
    let upserted = PgUserRepository::new(pool)
        .upsert_by_identity(&alice())
        .await
        .unwrap()
        .unwrap();
    assert!(upserted.created);
    let user = upserted.user;
    assert!(user.approved);
    assert_eq!(user.display_name, "Alice");
    assert_eq!(user.email, None);
    assert_eq!(user.locale, "de");
    assert_eq!(user.default_currency, Currency::from_code("EUR").unwrap());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn returns_the_same_user_without_writing(pool: PgPool) {
    let repository = PgUserRepository::new(pool.clone());
    let first = upsert(&repository, &alice()).await;
    let before = row_markers(&pool, first.id).await;
    let second = upsert(&repository, &alice()).await;
    assert_eq!(first, second);
    let after = row_markers(&pool, first.id).await;
    assert_eq!(after, before, "the row was written or locked");
    assert_eq!(after.1, "0");
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn refreshes_the_email_but_keeps_name_and_locale(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let first = upsert(&repository, &alice()).await;
    let renamed = NewUser {
        display_name: "Alice Example".to_owned(),
        email: Some("alice@example.com".to_owned()),
        locale: "en".to_owned(),
        ..alice()
    };
    let second = upsert(&repository, &renamed).await;
    assert_eq!(second.id, first.id);
    assert_eq!(second.display_name, "Alice");
    assert_eq!(second.email.as_deref(), Some("alice@example.com"));
    assert_eq!(second.locale, "de");
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_users_of_different_issuers_apart(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let here = upsert(&repository, &alice()).await;
    let elsewhere = NewUser {
        issuer: "https://other.example".to_owned(),
        ..alice()
    };
    let there = upsert(&repository, &elsewhere).await;
    assert_ne!(here.id, there.id);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_new_name_from_the_provider_alone_writes_nothing(pool: PgPool) {
    let repository = PgUserRepository::new(pool.clone());
    let first = upsert(&repository, &alice()).await;
    let before = row_markers(&pool, first.id).await;
    let renamed = NewUser {
        display_name: "Alice Example".to_owned(),
        ..alice()
    };
    let second = upsert(&repository, &renamed).await;
    assert_eq!(second, first);
    assert_eq!(row_markers(&pool, first.id).await, before);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn updates_the_profile(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let created = upsert(&repository, &alice()).await;
    let usd = Currency::from_code("USD").unwrap();
    let changed = repository
        .update(
            created.id,
            &ProfileUpdate {
                display_name: Some(Name::parse("Ali").unwrap()),
                default_currency: Some(usd),
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(changed.display_name, "Ali");
    assert_eq!(changed.default_currency, usd);

    let only_currency = repository
        .update(
            created.id,
            &ProfileUpdate {
                default_currency: Some(Currency::from_code("CHF").unwrap()),
                ..ProfileUpdate::default()
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(only_currency.display_name, "Ali");

    // The provider's name does not undo the change.
    let again = upsert(&repository, &alice()).await;
    assert_eq!(again, only_currency);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn updating_an_unknown_user_finds_none(pool: PgPool) {
    let missing = PgUserRepository::new(pool)
        .update(
            UserId::from_uuid(Uuid::from_u128(7)),
            &ProfileUpdate::default(),
        )
        .await
        .unwrap();
    assert_eq!(missing, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn tells_a_created_user_from_one_seen_before(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    assert!(
        repository
            .upsert_by_identity(&alice())
            .await
            .unwrap()
            .unwrap()
            .created
    );
    let changed = NewUser {
        email: Some("alice@example.com".to_owned()),
        ..alice()
    };
    assert!(
        !repository
            .upsert_by_identity(&changed)
            .await
            .unwrap()
            .unwrap()
            .created
    );
    assert!(
        !repository
            .upsert_by_identity(&changed)
            .await
            .unwrap()
            .unwrap()
            .created
    );
}

fn waiting(subject: &str) -> NewUser {
    NewUser {
        subject: subject.to_owned(),
        display_name: subject.to_owned(),
        approved: false,
        ..alice()
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn new_accounts_wait_until_approved(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let ada = upsert(&repository, &waiting("ada")).await;
    let bob = upsert(&repository, &waiting("bob")).await;
    upsert(&repository, &alice()).await;
    assert!(!ada.approved);

    let listed: Vec<_> = repository
        .list()
        .await
        .unwrap()
        .into_iter()
        .map(|account| account.user.id)
        .collect();
    assert_eq!(listed, [ada.id, bob.id]);
    assert_eq!(repository.find(ada.id).await.unwrap(), Some(ada.clone()));

    let approved = repository.approve(ada.id).await.unwrap().unwrap();
    assert!(approved.approved);
    assert_eq!(repository.approve(ada.id).await.unwrap(), None);
    assert_eq!(repository.find(ada.id).await.unwrap(), None);
    // Signing in again keeps the approval, whatever the use case says.
    assert!(upsert(&repository, &waiting("ada")).await.approved);
    assert_eq!(repository.list().await.unwrap().len(), 1);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_declined_account_is_never_approved_nor_created_again(pool: PgPool) {
    let repository = PgUserRepository::new(pool.clone());
    let ada = upsert(&repository, &waiting("ada")).await;

    let declined = repository.decline(ada.id).await.unwrap().unwrap();
    assert_eq!(declined.id, ada.id);
    assert_eq!(repository.approve(ada.id).await.unwrap(), None);
    // Again, for when deleting failed the first time.
    assert!(repository.decline(ada.id).await.unwrap().is_some());

    sqlx::query("DELETE FROM users WHERE id = $1")
        .bind(ada.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();
    assert_eq!(
        repository
            .upsert_by_identity(&waiting("ada"))
            .await
            .unwrap(),
        None
    );
    assert!(
        repository
            .upsert_by_identity(&waiting("bob"))
            .await
            .unwrap()
            .is_some()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_approved_account_cannot_be_declined(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let ada = upsert(&repository, &waiting("ada")).await;
    repository.approve(ada.id).await.unwrap().unwrap();

    assert_eq!(repository.decline(ada.id).await.unwrap(), None);
}
