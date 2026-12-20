//! Web sessions against `PostgreSQL`.

use application::ports::{NewUser, UserRepository};
use sqlx::types::Uuid;

use super::*;
use crate::postgres::{MIGRATOR, PgUserRepository};

async fn alice(pool: &PgPool) -> User {
    PgUserRepository::new(pool.clone())
        .upsert_by_identity(&NewUser {
            issuer: "https://auth.example/realms/schplitt".to_owned(),
            subject: "alice".to_owned(),
            display_name: "Alice".to_owned(),
            email: None,
            locale: "de".to_owned(),
            approved: true,
        })
        .await
        .unwrap()
        .unwrap()
        .user
}

fn sessions(pool: &PgPool) -> PgSessionRepository {
    PgSessionRepository::new(pool.clone(), SessionLifetime::default())
}

enum Column {
    LastSeenAt,
    ExpiresAt,
}

/// Moves one of the session's timestamps into the past, as if time had
/// passed; `created_at` moves along so the session still ends after it began.
async fn age(pool: &PgPool, token: &SessionToken, column: Column, by: &str) {
    let query = match column {
        Column::LastSeenAt => {
            "UPDATE web_sessions SET last_seen_at = last_seen_at - $2::interval,
                                     created_at = created_at - $2::interval
             WHERE token_hash = $1"
        }
        Column::ExpiresAt => {
            "UPDATE web_sessions SET expires_at = expires_at - $2::interval,
                                     created_at = created_at - $2::interval
             WHERE token_hash = $1"
        }
    };
    sqlx::query(query)
        .bind(sha256(token.as_str()).as_slice())
        .bind(by)
        .execute(pool)
        .await
        .unwrap();
}

async fn last_seen_xmin(pool: &PgPool) -> String {
    sqlx::query_scalar("SELECT xmin::text FROM web_sessions")
        .fetch_one(pool)
        .await
        .unwrap()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn tells_whose_session_it_is(pool: PgPool) {
    let issuer = "https://auth.example/realms/schplitt";
    let alice = alice(&pool).await;
    let sessions = sessions(&pool);
    let token = sessions.create(alice.id, "id-token").await.unwrap();
    let is = async |token: &str, issuer: &str, subject: &str| {
        sessions
            .is_of_identity(token, issuer, subject)
            .await
            .unwrap()
    };

    assert_eq!(is(token.as_str(), issuer, "alice").await, Some(true));
    assert_eq!(is(token.as_str(), issuer, "bob").await, Some(false));
    assert_eq!(
        is(token.as_str(), "https://other.example", "alice").await,
        Some(false)
    );
    assert_eq!(is("unknown", issuer, "alice").await, None);

    age(&pool, &token, Column::LastSeenAt, "8 days").await;
    assert_eq!(is(token.as_str(), issuer, "alice").await, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn finds_the_user_and_stores_only_a_hash(pool: PgPool) {
    let alice = alice(&pool).await;
    let token = sessions(&pool).create(alice.id, "id-token").await.unwrap();
    assert_eq!(token.as_str().len(), 43);

    let found = sessions(&pool).find_user(token.as_str()).await.unwrap();
    assert_eq!(found, Some(alice));

    let (hash, id): (Vec<u8>, Uuid) =
        sqlx::query_as("SELECT token_hash, user_id FROM web_sessions")
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(hash, sha256(token.as_str()));
    assert_eq!(UserId::from_uuid(id), found.unwrap().id);
    assert_eq!(sessions(&pool).find_user("guessed").await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn ends_after_a_week_unused_or_thirty_days_in_total(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);

    let idle = repository.create(alice.id, "id-token").await.unwrap();
    age(&pool, &idle, Column::LastSeenAt, "6 days 23 hours").await;
    assert!(repository.find_user(idle.as_str()).await.unwrap().is_some());
    age(&pool, &idle, Column::LastSeenAt, "7 days 1 hour").await;
    assert_eq!(repository.find_user(idle.as_str()).await.unwrap(), None);

    let old = repository.create(alice.id, "id-token").await.unwrap();
    age(&pool, &old, Column::ExpiresAt, "30 days").await;
    assert_eq!(repository.find_user(old.as_str()).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn records_use_at_most_every_five_minutes(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);
    let token = repository.create(alice.id, "id-token").await.unwrap();

    let before = last_seen_xmin(&pool).await;
    repository.find_user(token.as_str()).await.unwrap();
    assert_eq!(
        last_seen_xmin(&pool).await,
        before,
        "a fresh session was written"
    );

    age(&pool, &token, Column::LastSeenAt, "6 minutes").await;
    let aged = last_seen_xmin(&pool).await;
    repository.find_user(token.as_str()).await.unwrap();
    assert_ne!(last_seen_xmin(&pool).await, aged);
    let recent: bool =
        sqlx::query_scalar("SELECT last_seen_at > now() - interval '1 minute' FROM web_sessions")
            .fetch_one(&pool)
            .await
            .unwrap();
    assert!(recent);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_ends_the_session_and_returns_the_id_token(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);
    let token = repository.create(alice.id, "id-token").await.unwrap();

    assert_eq!(
        repository.delete(token.as_str()).await.unwrap().as_deref(),
        Some("id-token")
    );
    assert_eq!(repository.find_user(token.as_str()).await.unwrap(), None);
    assert_eq!(repository.delete(token.as_str()).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn cleans_up_only_ended_sessions(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);
    let live = repository.create(alice.id, "id-token").await.unwrap();
    let idle = repository.create(alice.id, "id-token").await.unwrap();
    let old = repository.create(alice.id, "id-token").await.unwrap();
    age(&pool, &idle, Column::LastSeenAt, "8 days").await;
    age(&pool, &old, Column::ExpiresAt, "31 days").await;

    assert_eq!(repository.delete_ended().await.unwrap(), 2);
    assert!(repository.find_user(live.as_str()).await.unwrap().is_some());
}

/// An unsigned ID token naming the provider's session `sid`; only its
/// payload is read.
fn id_token_with_sid(sid: Option<&str>) -> String {
    let claims = match sid {
        Some(sid) => format!(r#"{{"sub":"alice","sid":"{sid}"}}"#),
        None => r#"{"sub":"alice"}"#.to_owned(),
    };
    format!(
        "eyJhbGciOiJSUzI1NiJ9.{}.signature",
        URL_SAFE_NO_PAD.encode(claims)
    )
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn ends_the_sessions_of_a_provider_session(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);
    let laptop = repository
        .create(alice.id, &id_token_with_sid(Some("sid-laptop")))
        .await
        .unwrap();
    let phone = repository
        .create(alice.id, &id_token_with_sid(Some("sid-phone")))
        .await
        .unwrap();
    let issuer = "https://auth.example/realms/schplitt";

    // Someone else, or another provider: nothing ends.
    for (issuer, subject) in [(issuer, "bob"), ("https://other.example", "alice")] {
        let ended = repository
            .delete_for_provider_session(issuer, Some(subject), Some("sid-laptop"))
            .await
            .unwrap();
        assert_eq!(ended, 0);
    }
    let ended = repository
        .delete_for_provider_session(issuer, Some("alice"), Some("sid-laptop"))
        .await
        .unwrap();
    assert_eq!(ended, 1);
    assert_eq!(repository.find_user(laptop.as_str()).await.unwrap(), None);
    assert!(
        repository
            .find_user(phone.as_str())
            .await
            .unwrap()
            .is_some()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn ends_all_sessions_without_a_provider_session(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);
    repository
        .create(alice.id, &id_token_with_sid(Some("sid-1")))
        .await
        .unwrap();
    // Not a JWT: it ends only with all of them.
    repository.create(alice.id, "id-token").await.unwrap();
    let issuer = "https://auth.example/realms/schplitt";

    let ended = repository
        .delete_for_provider_session(issuer, Some("alice"), Some("sid-2"))
        .await
        .unwrap();
    assert_eq!(ended, 0);
    let ended = repository
        .delete_for_provider_session(issuer, Some("alice"), None)
        .await
        .unwrap();
    assert_eq!(ended, 2);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn finds_a_provider_session_without_the_user(pool: PgPool) {
    let alice = alice(&pool).await;
    let repository = sessions(&pool);
    let laptop = repository
        .create(alice.id, &id_token_with_sid(Some("sid-laptop")))
        .await
        .unwrap();
    let phone = repository
        .create(alice.id, &id_token_with_sid(Some("sid-phone")))
        .await
        .unwrap();
    let issuer = "https://auth.example/realms/schplitt";

    // Another provider's session of the same name ends nothing.
    let ended = repository
        .delete_for_provider_session("https://other.example", None, Some("sid-laptop"))
        .await
        .unwrap();
    assert_eq!(ended, 0);
    let ended = repository
        .delete_for_provider_session(issuer, None, Some("sid-laptop"))
        .await
        .unwrap();
    assert_eq!(ended, 1);
    assert_eq!(repository.find_user(laptop.as_str()).await.unwrap(), None);
    assert!(
        repository
            .find_user(phone.as_str())
            .await
            .unwrap()
            .is_some()
    );
    // Neither user nor session: nothing ends.
    let ended = repository
        .delete_for_provider_session(issuer, None, None)
        .await
        .unwrap();
    assert_eq!(ended, 0);
}
