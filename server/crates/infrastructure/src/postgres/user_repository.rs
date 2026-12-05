//! `UserRepository` adapter: users in `PostgreSQL`.

use application::ports::{
    NewUser, PendingAccount, PendingAccountRepository, ProfileRepository, ProfileUpdate,
    RepositoryError, UpsertedUser, UserRepository,
};
use async_trait::async_trait;
use chrono::{DateTime, Utc};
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
    SELECT id, display_name, email, locale, default_currency, approved_at IS NOT NULL AS approved
    FROM users
    WHERE issuer = $1 AND subject = $2";

/// Inserts a new user or refreshes the e-mail; the name is the user's own
/// once the user exists (ADR 0004). Only used when the user is new or the
/// e-mail changed: even a skipped `DO UPDATE` locks the row.
/// If a concurrent request already wrote the same values, the insert returns
/// no row and the second part reads the existing one. `xmax = 0` tells a
/// row the statement inserted from one it updated. A declined identity
/// gets no new row (ADR 0004).
const UPSERT: &str = "
    WITH upserted AS (
        INSERT INTO users (issuer, subject, display_name, email, locale, approved_at)
        SELECT $1, $2, $3, $4, $5, CASE WHEN $6 THEN now() END
        WHERE NOT EXISTS (
            SELECT 1 FROM declined_identities WHERE issuer = $1 AND subject = $2
        )
        ON CONFLICT (issuer, subject) DO UPDATE
            SET email = EXCLUDED.email,
                updated_at = now()
            WHERE users.email IS DISTINCT FROM EXCLUDED.email
        RETURNING id, display_name, email, locale, default_currency,
                  approved_at IS NOT NULL AS approved, xmax = 0 AS created
    )
    SELECT id, display_name, email, locale, default_currency, approved, created FROM upserted
    UNION ALL
    SELECT id, display_name, email, locale, default_currency, approved_at IS NOT NULL, false
    FROM users
    WHERE issuer = $1 AND subject = $2 AND NOT EXISTS (SELECT 1 FROM upserted)";

const UPDATE_PROFILE: &str = "
    UPDATE users
    SET display_name = coalesce($2, display_name),
        default_currency = coalesce($3, default_currency),
        updated_at = now()
    WHERE id = $1
    RETURNING id, display_name, email, locale, default_currency,
              approved_at IS NOT NULL AS approved";

const LIST_WAITING: &str = "
    SELECT id, display_name, email, locale, default_currency, false AS approved,
           created_at AS registered_at
    FROM users
    WHERE approved_at IS NULL
    ORDER BY created_at, id";

const DECLINED: &str = "
    SELECT EXISTS (SELECT 1 FROM declined_identities WHERE issuer = $1 AND subject = $2)";

const FIND_WAITING: &str = "
    SELECT id, display_name, email, locale, default_currency, false AS approved
    FROM users
    WHERE id = $1 AND approved_at IS NULL";

/// Refuses declined accounts: the row lock orders it against `DECLINE`.
const APPROVE: &str = "
    UPDATE users
    SET approved_at = now(), updated_at = now()
    WHERE id = $1 AND approved_at IS NULL AND declined_at IS NULL
    RETURNING id, display_name, email, locale, default_currency, true AS approved";

/// Marks the account declined and remembers its identity, in one statement.
const DECLINE: &str = "
    WITH declined AS (
        UPDATE users
        SET declined_at = coalesce(declined_at, now()), updated_at = now()
        WHERE id = $1 AND approved_at IS NULL
        RETURNING id, display_name, email, locale, default_currency, issuer, subject
    ), remembered AS (
        INSERT INTO declined_identities (issuer, subject)
        SELECT issuer, subject FROM declined
        ON CONFLICT DO NOTHING
    )
    SELECT id, display_name, email, locale, default_currency, false AS approved FROM declined";

/// A `users` row as the domain needs it; also read by the session adapter.
#[derive(sqlx::FromRow)]
pub(super) struct UserRow {
    id: Uuid,
    display_name: String,
    email: Option<String>,
    locale: String,
    default_currency: String,
    approved: bool,
}

/// A row of the upsert: the user, and whether the statement inserted it.
#[derive(sqlx::FromRow)]
struct UpsertedRow {
    #[sqlx(flatten)]
    user: UserRow,
    created: bool,
}

#[derive(sqlx::FromRow)]
struct WaitingRow {
    #[sqlx(flatten)]
    user: UserRow,
    registered_at: DateTime<Utc>,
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
            approved: row.approved,
        })
    }
}

#[async_trait]
impl UserRepository for PgUserRepository {
    async fn upsert_by_identity(
        &self,
        user: &NewUser,
    ) -> Result<Option<UpsertedUser>, RepositoryError> {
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
            return Ok(Some(UpsertedUser {
                user: row.try_into()?,
                created: false,
            }));
        }

        // If the same new user signs in twice at once, the losing statement's
        // snapshot can predate the winner's insert and find no row; trying
        // once more sees it.
        for _ in 0..2 {
            let row = sqlx::query_as::<_, UpsertedRow>(UPSERT)
                .bind(&user.issuer)
                .bind(&user.subject)
                .bind(&user.display_name)
                .bind(&user.email)
                .bind(&user.locale)
                .bind(user.approved)
                .fetch_optional(&self.pool)
                .await
                .map_err(storage)?;
            if let Some(row) = row {
                return Ok(Some(UpsertedUser {
                    user: row.user.try_into()?,
                    created: row.created,
                }));
            }
            let declined: bool = sqlx::query_scalar(DECLINED)
                .bind(&user.issuer)
                .bind(&user.subject)
                .fetch_one(&self.pool)
                .await
                .map_err(storage)?;
            if declined {
                return Ok(None);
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

#[async_trait]
impl PendingAccountRepository for PgUserRepository {
    async fn list(&self) -> Result<Vec<PendingAccount>, RepositoryError> {
        sqlx::query_as::<_, WaitingRow>(LIST_WAITING)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(|row| {
                Ok(PendingAccount {
                    user: row.user.try_into()?,
                    registered_at: row.registered_at,
                })
            })
            .collect()
    }

    async fn find(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        self.fetch_user(FIND_WAITING, user).await
    }

    async fn approve(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        self.fetch_user(APPROVE, user).await
    }

    async fn decline(&self, user: UserId) -> Result<Option<User>, RepositoryError> {
        self.fetch_user(DECLINE, user).await
    }
}

impl PgUserRepository {
    async fn fetch_user(
        &self,
        query: &'static str,
        user: UserId,
    ) -> Result<Option<User>, RepositoryError> {
        sqlx::query_as::<_, UserRow>(query)
            .bind(user.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(User::try_from)
            .transpose()
    }
}

#[cfg(test)]
mod tests;
