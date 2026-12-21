//! `PgAccountRepository` against `PostgreSQL`.

use application::ports::{GroupRepository, NewGroup, ProviderAccountError};
use domain::{GroupPermissions, Name, Role};
use sqlx::PgPool;

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::{eur, trip, user};

fn nothing_more<'a>() -> BeforeCommit<'a> {
    Box::pin(async { Ok(()) })
}

/// Adds `user` to the group as a member with an account.
async fn join(pool: &PgPool, group: GroupId, user: UserId, role: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO group_members (group_id, user_id, role) VALUES ($1, $2, $3) RETURNING id",
    )
    .bind(group.as_uuid())
    .bind(user.as_uuid())
    .bind(role)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn user_exists(pool: &PgPool, user: UserId) -> bool {
    sqlx::query_scalar("SELECT EXISTS (SELECT 1 FROM users WHERE id = $1)")
        .bind(user.as_uuid())
        .fetch_one(pool)
        .await
        .unwrap()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_identity_is_the_issuer_and_subject(pool: PgPool) {
    let alice = user(&pool, "alice", "Alice").await;
    let accounts = PgAccountRepository::new(pool);
    let identity = accounts.identity(alice.id).await.unwrap().unwrap();
    assert_eq!(
        (identity.issuer.as_str(), identity.subject.as_str()),
        ("https://auth.example", "alice")
    );
    accounts
        .delete(alice.id, &[], nothing_more())
        .await
        .unwrap();
    assert_eq!(accounts.identity(alice.id).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_become_placeholders_and_their_invites_end(pool: PgPool) {
    let trip = trip(&pool).await;
    let ben = user(&pool, "ben", "Ben").await;
    let ben_member = join(&pool, trip.id, ben.id, "owner").await;
    sqlx::query(
        "INSERT INTO invites (group_id, token_hash, expires_at, created_by)
         VALUES ($1, decode(repeat('ab', 32), 'hex'), now() + interval '1 day', $2)",
    )
    .bind(trip.id.as_uuid())
    .bind(ben.id.as_uuid())
    .execute(&pool)
    .await
    .unwrap();

    PgAccountRepository::new(pool.clone())
        .delete(ben.id, &[], nothing_more())
        .await
        .unwrap();

    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    let member = group
        .members
        .iter()
        .find(|member| member.id.as_uuid() == ben_member)
        .unwrap();
    assert_eq!(
        (member.user, member.display_name.as_str(), member.role),
        (None, "Ben", Role::Member)
    );
    assert!(!user_exists(&pool, ben.id).await);
    let open: i64 = sqlx::query_scalar("SELECT count(*) FROM invites WHERE revoked_at IS NULL")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(open, 0);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn groups_are_deleted_only_while_nobody_else_has_an_account_there(pool: PgPool) {
    let trip = trip(&pool).await;
    let solo = trip
        .groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Solo").unwrap(),
                base_currency: eur(),
                permissions: GroupPermissions::default(),
                categories: Vec::new(),
            },
            &trip.alice,
        )
        .await
        .unwrap();
    // Ben joined the trip after the use case looked.
    let ben = user(&pool, "ben", "Ben").await;
    join(&pool, trip.id, ben.id, "member").await;

    let result = PgAccountRepository::new(pool.clone())
        .delete(trip.alice.id, &[trip.id, solo.group.id], nothing_more())
        .await;

    assert!(matches!(result, Err(AccountWriteError::GroupChanged)));
    assert!(user_exists(&pool, trip.alice.id).await);
    assert!(trip.groups.find(solo.group.id).await.unwrap().is_some());

    // Alice is still the trip's only owner.
    let result = PgAccountRepository::new(pool.clone())
        .delete(trip.alice.id, &[solo.group.id], nothing_more())
        .await;
    assert!(matches!(result, Err(AccountWriteError::GroupChanged)));

    // Once Ben owns both groups too, they stay.
    join(&pool, solo.group.id, ben.id, "member").await;
    sqlx::query("UPDATE group_members SET role = 'owner' WHERE user_id = $1")
        .bind(ben.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();
    PgAccountRepository::new(pool.clone())
        .delete(trip.alice.id, &[], nothing_more())
        .await
        .unwrap();
    assert!(trip.groups.find(solo.group.id).await.unwrap().is_some());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_failing_provider_leaves_everything_as_it_was(pool: PgPool) {
    let trip = trip(&pool).await;
    let result = PgAccountRepository::new(pool.clone())
        .delete(
            trip.alice.id,
            &[trip.id],
            Box::pin(async { Err(ProviderAccountError("down".into())) }),
        )
        .await;
    assert!(matches!(result, Err(AccountWriteError::Provider(_))));
    assert!(user_exists(&pool, trip.alice.id).await);
    assert!(trip.groups.find(trip.id).await.unwrap().is_some());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_only_member_with_an_account_takes_the_group_along(pool: PgPool) {
    let trip = trip(&pool).await;
    PgAccountRepository::new(pool.clone())
        .delete(trip.alice.id, &[trip.id], nothing_more())
        .await
        .unwrap();
    assert!(trip.groups.find(trip.id).await.unwrap().is_none());
    assert!(!user_exists(&pool, trip.alice.id).await);
}
