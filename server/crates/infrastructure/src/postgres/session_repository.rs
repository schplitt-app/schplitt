//! `SessionRepository` adapter: web sessions in `PostgreSQL` (ADR 0002).

use std::time::Duration;

use application::ports::{RepositoryError, SessionLifetime, SessionRepository, SessionToken};
use async_trait::async_trait;
use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use domain::{User, UserId};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::storage;
use super::user_repository::UserRow;
use crate::random_token::{random_token, sha256};

pub struct PgSessionRepository {
    pool: PgPool,
    lifetime: SessionLifetime,
}

#[derive(sqlx::FromRow)]
struct SessionRow {
    #[sqlx(flatten)]
    user: UserRow,
    /// Use was last recorded longer ago than the activity interval.
    record_use: bool,
}

fn seconds(duration: Duration) -> i64 {
    i64::try_from(duration.as_secs()).unwrap_or(i64::MAX)
}

impl PgSessionRepository {
    #[must_use]
    pub fn new(pool: PgPool, lifetime: SessionLifetime) -> Self {
        Self { pool, lifetime }
    }

    /// Deletes sessions that have ended and returns how many. Lookups ignore
    /// them anyway; this only keeps the table small.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn delete_ended(&self) -> Result<u64, RepositoryError> {
        let result = sqlx::query(
            "DELETE FROM web_sessions
             WHERE expires_at <= now() OR last_seen_at <= now() - $1 * interval '1 second'",
        )
        .bind(seconds(self.lifetime.idle_timeout))
        .execute(&self.pool)
        .await
        .map_err(storage)?;
        Ok(result.rows_affected())
    }
}

#[async_trait]
impl SessionRepository for PgSessionRepository {
    async fn create(&self, user: UserId, id_token: &str) -> Result<SessionToken, RepositoryError> {
        let token = random_token();
        sqlx::query(
            "INSERT INTO web_sessions (token_hash, user_id, id_token, expires_at)
             VALUES ($1, $2, $3, now() + $4 * interval '1 second')",
        )
        .bind(sha256(&token).as_slice())
        .bind(user.as_uuid())
        .bind(id_token)
        .bind(seconds(self.lifetime.max_age))
        .execute(&self.pool)
        .await
        .map_err(storage)?;
        Ok(SessionToken::new(token))
    }

    async fn find_user(&self, token: &str) -> Result<Option<User>, RepositoryError> {
        let hash = sha256(token);
        // A session has ended when it reached `expires_at` or was not used
        // within the idle timeout.
        let row = sqlx::query_as::<_, SessionRow>(
            "SELECT u.id, u.display_name, u.email, u.locale, u.default_currency,
                    u.approved_at IS NOT NULL AS approved,
                    s.last_seen_at <= now() - $3 * interval '1 second' AS record_use
             FROM web_sessions s JOIN users u ON u.id = s.user_id
             WHERE s.token_hash = $1
               AND s.expires_at > now()
               AND s.last_seen_at > now() - $2 * interval '1 second'",
        )
        .bind(hash.as_slice())
        .bind(seconds(self.lifetime.idle_timeout))
        .bind(seconds(self.lifetime.activity_interval))
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?;
        let Some(row) = row else {
            return Ok(None);
        };
        if row.record_use {
            sqlx::query(
                "UPDATE web_sessions SET last_seen_at = now(), updated_at = now()
                 WHERE token_hash = $1",
            )
            .bind(hash.as_slice())
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        }
        row.user.try_into().map(Some)
    }

    async fn is_of_identity(
        &self,
        token: &str,
        issuer: &str,
        subject: &str,
    ) -> Result<bool, RepositoryError> {
        sqlx::query_scalar(
            "SELECT EXISTS (
                 SELECT FROM web_sessions s JOIN users u ON u.id = s.user_id
                 WHERE s.token_hash = $1
                   AND s.expires_at > now()
                   AND s.last_seen_at > now() - $2 * interval '1 second'
                   AND u.issuer = $3 AND u.subject = $4)",
        )
        .bind(sha256(token).as_slice())
        .bind(seconds(self.lifetime.idle_timeout))
        .bind(issuer)
        .bind(subject)
        .fetch_one(&self.pool)
        .await
        .map_err(storage)
    }

    async fn delete(&self, token: &str) -> Result<Option<String>, RepositoryError> {
        sqlx::query_scalar("DELETE FROM web_sessions WHERE token_hash = $1 RETURNING id_token")
            .bind(sha256(token).as_slice())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)
    }

    async fn delete_for_provider_session(
        &self,
        issuer: &str,
        subject: Option<&str>,
        session_id: Option<&str>,
    ) -> Result<u64, RepositoryError> {
        if subject.is_none() && session_id.is_none() {
            return Ok(0);
        }
        // Without a subject, every web session of the provider's users is
        // read to find the one with the session; there are few of them.
        let sessions: Vec<(Uuid, String)> = sqlx::query_as(
            "SELECT s.id, s.id_token
             FROM web_sessions s JOIN users u ON u.id = s.user_id
             WHERE u.issuer = $1 AND ($2::text IS NULL OR u.subject = $2)",
        )
        .bind(issuer)
        .bind(subject)
        .fetch_all(&self.pool)
        .await
        .map_err(storage)?;
        let ended: Vec<Uuid> = sessions
            .into_iter()
            .filter(|(_, id_token)| {
                session_id.is_none_or(|sid| provider_session(id_token).as_deref() == Some(sid))
            })
            .map(|(id, _)| id)
            .collect();
        if ended.is_empty() {
            return Ok(0);
        }
        let result = sqlx::query("DELETE FROM web_sessions WHERE id = ANY($1)")
            .bind(&ended)
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(result.rows_affected())
    }
}

/// The provider's session (`sid`) named in a stored ID token. The token
/// was verified when the session began, so it is only read here.
fn provider_session(id_token: &str) -> Option<String> {
    #[derive(serde::Deserialize)]
    struct Claims {
        sid: Option<String>,
    }
    let payload = id_token.split('.').nth(1)?;
    let json = URL_SAFE_NO_PAD.decode(payload.trim_end_matches('=')).ok()?;
    serde_json::from_slice::<Claims>(&json).ok()?.sid
}

#[cfg(test)]
mod tests;
