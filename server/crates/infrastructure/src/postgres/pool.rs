//! Connection pool and the migrations embedded in the binary.

use sqlx::PgPool;
use sqlx::migrate::{MigrateError, Migrator};
use sqlx::postgres::PgPoolOptions;

/// Migrations from `server/migrations`, compiled into the binary.
pub static MIGRATOR: Migrator = sqlx::migrate!("../../migrations");

#[derive(Debug, thiserror::Error)]
pub enum DatabaseError {
    #[error("cannot connect to the database")]
    Connect(#[source] sqlx::Error),
    #[error("cannot apply the database migrations")]
    Migrate(#[from] MigrateError),
}

/// Connects to the database and applies pending migrations. Several server
/// instances may start at once: `SQLx` serialises migrations with an
/// advisory lock.
///
/// # Errors
///
/// [`DatabaseError::Connect`] if the database is unreachable or rejects the
/// credentials, [`DatabaseError::Migrate`] if a migration fails or an applied
/// migration was changed afterwards.
pub async fn connect_and_migrate(url: &str) -> Result<PgPool, DatabaseError> {
    let pool = connect(url, 10).await?;
    MIGRATOR.run(&pool).await?;
    Ok(pool)
}

/// Connects a pool of at most `max_connections` without migrating, for
/// work that needs connections of its own.
///
/// # Errors
///
/// [`DatabaseError::Connect`] if the database is unreachable or rejects the
/// credentials.
pub async fn connect(url: &str, max_connections: u32) -> Result<PgPool, DatabaseError> {
    PgPoolOptions::new()
        .max_connections(max_connections)
        .connect(url)
        .await
        .map_err(DatabaseError::Connect)
}
