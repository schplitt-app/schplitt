//! `PgProcessedMutationRepository` against `PostgreSQL`.

use std::time::Duration;

use sqlx::types::Uuid;

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::user;

fn mutation(n: u128) -> MutationId {
    MutationId::from_uuid(Uuid::from_u128(
        0x0190_0000_0000_7000_8000_0000_0000_0000 + n,
    ))
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn remembers_recorded_mutations_per_user(pool: PgPool) {
    let processed = PgProcessedMutationRepository::new(pool.clone());
    let alice = user(&pool, "alice", "Alice").await;
    let bob = user(&pool, "bob", "Bob").await;

    let claim = processed.claim(alice.id, mutation(1)).await.unwrap();
    assert!(!claim.was_applied());
    claim.record().await.unwrap();
    assert!(
        processed
            .claim(alice.id, mutation(1))
            .await
            .unwrap()
            .was_applied()
    );
    assert!(
        !processed
            .claim(bob.id, mutation(1))
            .await
            .unwrap()
            .was_applied()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_dropped_claim_records_nothing(pool: PgPool) {
    let processed = PgProcessedMutationRepository::new(pool.clone());
    let alice = user(&pool, "alice", "Alice").await;
    drop(processed.claim(alice.id, mutation(1)).await.unwrap());
    assert!(
        !processed
            .claim(alice.id, mutation(1))
            .await
            .unwrap()
            .was_applied()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_same_mutation_waits_for_the_first_claim(pool: PgPool) {
    let processed = std::sync::Arc::new(PgProcessedMutationRepository::new(pool.clone()));
    let alice = user(&pool, "alice", "Alice").await;
    let first = processed.claim(alice.id, mutation(1)).await.unwrap();

    let waiting = tokio::spawn({
        let processed = processed.clone();
        async move {
            processed
                .claim(alice.id, mutation(1))
                .await
                .unwrap()
                .was_applied()
        }
    });
    // Another mutation does not wait.
    let other = processed.claim(alice.id, mutation(2)).await.unwrap();
    assert!(!other.was_applied());
    tokio::time::sleep(Duration::from_millis(200)).await;
    assert!(!waiting.is_finished());

    first.record().await.unwrap();
    assert!(waiting.await.unwrap());
}
