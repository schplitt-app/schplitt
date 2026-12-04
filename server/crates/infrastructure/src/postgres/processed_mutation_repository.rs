//! `ProcessedMutationRepository` adapter: `processed_mutations` in
//! `PostgreSQL` (ADR 0007).
//!
//! A claim is a transaction that holds an advisory lock on the user and
//! mutation ID; it records the mutation and commits, or rolls back when
//! dropped. Claims wait on the lock while the mutation is applied through
//! other connections, so they take theirs from a pool of their own: on a
//! shared pool, waiting claims could take every connection the applying
//! ones need.

use application::ports::{MutationClaim, MutationId, ProcessedMutationRepository, RepositoryError};
use async_trait::async_trait;
use domain::UserId;
use sqlx::{PgPool, Postgres, Transaction};

use super::storage;

pub struct PgProcessedMutationRepository {
    claims: PgPool,
}

impl PgProcessedMutationRepository {
    /// `claims` is the pool for claims alone; its size bounds how many
    /// mutations are applied at once.
    #[must_use]
    pub fn new(claims: PgPool) -> Self {
        Self { claims }
    }
}

/// Waits for a claim on the same mutation to end. A hash collision makes
/// two mutations wait for each other, which does no harm.
const LOCK: &str = "
    SELECT pg_advisory_xact_lock(hashtextextended($1::text || '/' || $2::text, 0))";

const CONTAINS: &str = "
    SELECT EXISTS (SELECT 1 FROM processed_mutations WHERE user_id = $1 AND mutation_id = $2)";

const RECORD: &str = "
    INSERT INTO processed_mutations (user_id, mutation_id) VALUES ($1, $2)
    ON CONFLICT DO NOTHING";

struct PgMutationClaim {
    transaction: Transaction<'static, Postgres>,
    user: UserId,
    id: MutationId,
    applied: bool,
}

#[async_trait]
impl ProcessedMutationRepository for PgProcessedMutationRepository {
    async fn claim(
        &self,
        user: UserId,
        id: MutationId,
    ) -> Result<Box<dyn MutationClaim>, RepositoryError> {
        let mut transaction = self.claims.begin().await.map_err(storage)?;
        sqlx::query(LOCK)
            .bind(user.as_uuid())
            .bind(id.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        // Read committed: after the lock, this sees what a claim that held
        // it before recorded.
        let applied = sqlx::query_scalar(CONTAINS)
            .bind(user.as_uuid())
            .bind(id.as_uuid())
            .fetch_one(&mut *transaction)
            .await
            .map_err(storage)?;
        Ok(Box::new(PgMutationClaim {
            transaction,
            user,
            id,
            applied,
        }))
    }
}

#[async_trait]
impl MutationClaim for PgMutationClaim {
    fn was_applied(&self) -> bool {
        self.applied
    }

    async fn record(mut self: Box<Self>) -> Result<(), RepositoryError> {
        sqlx::query(RECORD)
            .bind(self.user.as_uuid())
            .bind(self.id.as_uuid())
            .execute(&mut *self.transaction)
            .await
            .map_err(storage)?;
        self.transaction.commit().await.map_err(storage)
    }
}

#[cfg(test)]
mod tests;
