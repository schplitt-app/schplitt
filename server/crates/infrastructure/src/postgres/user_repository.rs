//! `UserRepository` adapter: users in `PostgreSQL`.

use application::ports::{
    NewUser, ProfileRepository, ProfileUpdate, RepositoryError, UserRepository,
};
use async_trait::async_trait;
use domain::{Currency, Name, User, UserId};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::storage;

pub struct PgUserRepository {
    pool: PgPool,
}

impl PgUserRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

const SELECT: &str = "
    SELECT id, display_name, email, locale, default_currency FROM users
    WHERE issuer = $1 AND subject = $2";

/// Inserts a new user or refreshes the e-mail; the name is the user's own
/// once the user exists (ADR 0004). Only used when the user is new or the
/// e-mail changed: even a skipped `DO UPDATE` locks the row.
/// If a concurrent request already wrote the same values, the insert returns
/// no row and the second part reads the existing one.
const UPSERT: &str = "
    WITH upserted AS (
        INSERT INTO users (issuer, subject, display_name, email, locale)
        VALUES ($1, $2, $3, $4, $5)
        ON CONFLICT (issuer, subject) DO UPDATE
            SET email = EXCLUDED.email,
                updated_at = now()
            WHERE users.email IS DISTINCT FROM EXCLUDED.email
        RETURNING id, display_name, email, locale, default_currency
    )
    SELECT id, display_name, email, locale, default_currency FROM upserted
    UNION ALL
    SELECT id, display_name, email, locale, default_currency FROM users
    WHERE issuer = $1 AND subject = $2 AND NOT EXISTS (SELECT 1 FROM upserted)";

const UPDATE_PROFILE: &str = "
    UPDATE users
    SET display_name = coalesce($2, display_name),
        default_currency = coalesce($3, default_currency),
        updated_at = now()
    WHERE id = $1
    RETURNING id, display_name, email, locale, default_currency";

/// A `users` row as the domain needs it; also read by the session adapter.
#[derive(sqlx::FromRow)]
pub(super) struct UserRow {
    id: Uuid,
    display_name: String,
    email: Option<String>,
    locale: String,
    default_currency: String,
}

impl TryFrom<UserRow> for User {
    type Error = RepositoryError;

    fn try_from(row: UserRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: UserId::from_uuid(row.id),
            display_name: row.display_name,
            email: row.email,
            locale: row.locale,
            default_currency: Currency::from_code(&row.default_currency).map_err(storage)?,
        })
    }
}

#[async_trait]
impl UserRepository for PgUserRepository {
    async fn upsert_by_identity(&self, user: &NewUser) -> Result<User, RepositoryError> {
        // Ordinary requests only read.
        let existing = sqlx::query_as::<_, UserRow>(SELECT)
            .bind(&user.issuer)
            .bind(&user.subject)
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        if let Some(row) = existing
            && row.email == user.email
        {
            return row.try_into();
        }

        // If the same new user signs in twice at once, the losing statement's
        // snapshot can predate the winner's insert and find no row; trying
        // once more sees it.
        for _ in 0..2 {
            let row = sqlx::query_as::<_, UserRow>(UPSERT)
                .bind(&user.issuer)
                .bind(&user.subject)
                .bind(&user.display_name)
                .bind(&user.email)
                .bind(&user.locale)
                .fetch_optional(&self.pool)
                .await
                .map_err(storage)?;
            if let Some(row) = row {
                return row.try_into();
            }
        }
        Err(RepositoryError("user row missing after upsert".into()))
    }
}

#[async_trait]
impl ProfileRepository for PgUserRepository {
    async fn update(
        &self,
        user: UserId,
        update: &ProfileUpdate,
    ) -> Result<Option<User>, RepositoryError> {
        sqlx::query_as::<_, UserRow>(UPDATE_PROFILE)
            .bind(user.as_uuid())
            .bind(update.display_name.as_ref().map(Name::as_str))
            .bind(update.default_currency.map(Currency::code))
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(User::try_from)
            .transpose()
    }
}

#[cfg(test)]
mod tests;
