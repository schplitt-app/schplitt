//! The server's VAPID key for Web Push (ADR 0008), stored once and never
//! replaced. Not a port: only the composition root needs it.

use application::ports::RepositoryError;
use sqlx::PgPool;

use super::storage;

pub struct PgVapidKeyRepository {
    pool: PgPool,
}

impl PgVapidKeyRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// The stored key; stores `candidate` first if there is none. Servers
    /// that start at the same time all get the key that was stored first.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn load_or_insert(&self, candidate: &[u8]) -> Result<Vec<u8>, RepositoryError> {
        sqlx::query("INSERT INTO vapid_key (private_key) VALUES ($1) ON CONFLICT (id) DO NOTHING")
            .bind(candidate)
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        sqlx::query_scalar("SELECT private_key FROM vapid_key")
            .fetch_one(&self.pool)
            .await
            .map_err(storage)
    }
}

#[cfg(test)]
mod tests;
