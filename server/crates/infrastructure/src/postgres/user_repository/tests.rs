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
    }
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
    let user = PgUserRepository::new(pool)
        .upsert_by_identity(&alice())
        .await
        .unwrap();
    assert_eq!(user.display_name, "Alice");
    assert_eq!(user.email, None);
    assert_eq!(user.locale, "de");
    assert_eq!(user.default_currency, Currency::from_code("EUR").unwrap());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn returns_the_same_user_without_writing(pool: PgPool) {
    let repository = PgUserRepository::new(pool.clone());
    let first = repository.upsert_by_identity(&alice()).await.unwrap();
    let before = row_markers(&pool, first.id).await;
    let second = repository.upsert_by_identity(&alice()).await.unwrap();
    assert_eq!(first, second);
    let after = row_markers(&pool, first.id).await;
    assert_eq!(after, before, "the row was written or locked");
    assert_eq!(after.1, "0");
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn refreshes_the_email_but_keeps_name_and_locale(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let first = repository.upsert_by_identity(&alice()).await.unwrap();
    let renamed = NewUser {
        display_name: "Alice Example".to_owned(),
        email: Some("alice@example.com".to_owned()),
        locale: "en".to_owned(),
        ..alice()
    };
    let second = repository.upsert_by_identity(&renamed).await.unwrap();
    assert_eq!(second.id, first.id);
    assert_eq!(second.display_name, "Alice");
    assert_eq!(second.email.as_deref(), Some("alice@example.com"));
    assert_eq!(second.locale, "de");
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_users_of_different_issuers_apart(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let here = repository.upsert_by_identity(&alice()).await.unwrap();
    let elsewhere = NewUser {
        issuer: "https://other.example".to_owned(),
        ..alice()
    };
    let there = repository.upsert_by_identity(&elsewhere).await.unwrap();
    assert_ne!(here.id, there.id);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_new_name_from_the_provider_alone_writes_nothing(pool: PgPool) {
    let repository = PgUserRepository::new(pool.clone());
    let first = repository.upsert_by_identity(&alice()).await.unwrap();
    let before = row_markers(&pool, first.id).await;
    let renamed = NewUser {
        display_name: "Alice Example".to_owned(),
        ..alice()
    };
    let second = repository.upsert_by_identity(&renamed).await.unwrap();
    assert_eq!(second, first);
    assert_eq!(row_markers(&pool, first.id).await, before);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn updates_the_profile(pool: PgPool) {
    let repository = PgUserRepository::new(pool);
    let created = repository.upsert_by_identity(&alice()).await.unwrap();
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
    let again = repository.upsert_by_identity(&alice()).await.unwrap();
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
