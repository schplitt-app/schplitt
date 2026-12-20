//! `AgentRepository` adapter for `PostgreSQL` (ADR 0012).

use application::ports::{AgentRepository, RepositoryError};
use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use domain::{
    AGENT_KEY_PREFIX, AgentAccess, AgentApp, AgentAppId, AgentAppStatus, AgentClientInfo, AgentKey,
    AgentKeyId, AgentKeyName, User, UserId,
};
use sqlx::PgPool;
use uuid::Uuid;

use super::user_repository::UserRow;
use super::{corrupt, storage};
use crate::random_token::{random_token, sha256};

pub struct PgAgentRepository {
    pool: PgPool,
}

impl PgAgentRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct AppRow {
    id: Uuid,
    client_id: String,
    name: String,
    origin: Option<String>,
    status: String,
    created_at: DateTime<Utc>,
    last_used_at: Option<DateTime<Utc>>,
}

impl TryFrom<AppRow> for AgentApp {
    type Error = RepositoryError;

    fn try_from(row: AppRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: AgentAppId::from_uuid(row.id),
            client_id: row.client_id,
            name: row.name,
            origin: row.origin,
            status: AgentAppStatus::parse(&row.status)
                .map_err(|_| corrupt("unknown agent app status"))?,
            created_at: row.created_at,
            last_used_at: row.last_used_at,
        })
    }
}

#[derive(sqlx::FromRow)]
struct KeyRow {
    id: Uuid,
    name: String,
    created_at: DateTime<Utc>,
    expires_at: DateTime<Utc>,
    last_used_at: Option<DateTime<Utc>>,
}

impl TryFrom<KeyRow> for AgentKey {
    type Error = RepositoryError;

    fn try_from(row: KeyRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: AgentKeyId::from_uuid(row.id),
            name: AgentKeyName::parse(&row.name).map_err(|_| corrupt("invalid agent key name"))?,
            created_at: row.created_at,
            expires_at: row.expires_at,
            last_used_at: row.last_used_at,
        })
    }
}

#[async_trait]
impl AgentRepository for PgAgentRepository {
    async fn access(&self, user: UserId) -> Result<AgentAccess, RepositoryError> {
        let access: Option<String> =
            sqlx::query_scalar("SELECT ai_access FROM users WHERE id = $1")
                .bind(user.as_uuid())
                .fetch_optional(&self.pool)
                .await
                .map_err(storage)?;
        access.map_or(Ok(AgentAccess::None), |access| {
            AgentAccess::parse(&access).map_err(|_| corrupt("unknown agent access"))
        })
    }

    async fn set_access(&self, user: UserId, access: AgentAccess) -> Result<(), RepositoryError> {
        sqlx::query("UPDATE users SET ai_access = $2, updated_at = now() WHERE id = $1")
            .bind(user.as_uuid())
            .bind(access.as_str())
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(())
    }

    async fn find_app(
        &self,
        user: UserId,
        client_id: &str,
    ) -> Result<Option<AgentApp>, RepositoryError> {
        sqlx::query_as::<_, AppRow>(
            "SELECT id, client_id, name, origin, status, created_at, last_used_at FROM agent_apps WHERE user_id = $1 AND client_id = $2",
        )
        .bind(user.as_uuid())
        .bind(client_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?
        .map(TryInto::try_into)
        .transpose()
    }

    async fn add_app(
        &self,
        user: UserId,
        client_id: &str,
        info: &AgentClientInfo,
    ) -> Result<AgentApp, RepositoryError> {
        // The no-op update makes the row come back also when another
        // request added it first.
        sqlx::query_as::<_, AppRow>(
            "INSERT INTO agent_apps (user_id, client_id, name, origin)
             VALUES ($1, $2, $3, $4)
             ON CONFLICT (user_id, client_id) DO UPDATE SET client_id = EXCLUDED.client_id
             RETURNING id, client_id, name, origin, status, created_at, last_used_at",
        )
        .bind(user.as_uuid())
        .bind(client_id)
        .bind(&info.name)
        .bind(info.origin.as_deref())
        .fetch_one(&self.pool)
        .await
        .map_err(storage)?
        .try_into()
    }

    async fn apps(&self, user: UserId) -> Result<Vec<AgentApp>, RepositoryError> {
        sqlx::query_as::<_, AppRow>(
            "SELECT id, client_id, name, origin, status, created_at, last_used_at FROM agent_apps WHERE user_id = $1 ORDER BY id DESC",
        )
        .bind(user.as_uuid())
        .fetch_all(&self.pool)
        .await
        .map_err(storage)?
        .into_iter()
        .map(TryInto::try_into)
        .collect()
    }

    async fn set_status(
        &self,
        user: UserId,
        id: AgentAppId,
        status: AgentAppStatus,
    ) -> Result<Option<AgentApp>, RepositoryError> {
        sqlx::query_as::<_, AppRow>(
            "UPDATE agent_apps SET status = $3, updated_at = now()
             WHERE user_id = $1 AND id = $2
             RETURNING id, client_id, name, origin, status, created_at, last_used_at",
        )
        .bind(user.as_uuid())
        .bind(id.as_uuid())
        .bind(status.as_str())
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?
        .map(TryInto::try_into)
        .transpose()
    }

    async fn approve_pending(
        &self,
        user: UserId,
        id: AgentAppId,
    ) -> Result<Option<AgentApp>, RepositoryError> {
        sqlx::query_as::<_, AppRow>(
            "UPDATE agent_apps SET status = $3, updated_at = now()
             WHERE user_id = $1 AND id = $2 AND status = $4
             RETURNING id, client_id, name, origin, status, created_at, last_used_at",
        )
        .bind(user.as_uuid())
        .bind(id.as_uuid())
        .bind(AgentAppStatus::Approved.as_str())
        .bind(AgentAppStatus::Pending.as_str())
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?
        .map(TryInto::try_into)
        .transpose()
    }

    async fn remove_app(&self, user: UserId, id: AgentAppId) -> Result<bool, RepositoryError> {
        let result = sqlx::query("DELETE FROM agent_apps WHERE user_id = $1 AND id = $2")
            .bind(user.as_uuid())
            .bind(id.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(result.rows_affected() > 0)
    }

    async fn app_used(&self, id: AgentAppId) -> Result<(), RepositoryError> {
        // At most once a minute, so busy agents don't write on every call.
        sqlx::query(
            "UPDATE agent_apps SET last_used_at = now() WHERE id = $1
             AND (last_used_at IS NULL OR last_used_at < now() - interval '1 minute')",
        )
        .bind(id.as_uuid())
        .execute(&self.pool)
        .await
        .map_err(storage)?;
        Ok(())
    }

    async fn create_key(
        &self,
        user: UserId,
        name: &AgentKeyName,
        lifetime: TimeDelta,
    ) -> Result<(AgentKey, String), RepositoryError> {
        let token = format!("{AGENT_KEY_PREFIX}{}", random_token());
        let row = sqlx::query_as::<_, KeyRow>(
            "INSERT INTO agent_keys (user_id, name, token_hash, expires_at)
             VALUES ($1, $2, $3, now() + $4)
             RETURNING id, name, created_at, expires_at, last_used_at",
        )
        .bind(user.as_uuid())
        .bind(name.as_str())
        .bind(sha256(&token).as_slice())
        .bind(lifetime)
        .fetch_one(&self.pool)
        .await
        .map_err(storage)?;
        Ok((row.try_into()?, token))
    }

    async fn keys(&self, user: UserId) -> Result<Vec<AgentKey>, RepositoryError> {
        sqlx::query_as::<_, KeyRow>(
            "SELECT id, name, created_at, expires_at, last_used_at FROM agent_keys
             WHERE user_id = $1 AND revoked_at IS NULL AND expires_at > now()
             ORDER BY id DESC",
        )
        .bind(user.as_uuid())
        .fetch_all(&self.pool)
        .await
        .map_err(storage)?
        .into_iter()
        .map(TryInto::try_into)
        .collect()
    }

    async fn revoke_key(&self, user: UserId, id: AgentKeyId) -> Result<bool, RepositoryError> {
        let result = sqlx::query(
            "UPDATE agent_keys SET revoked_at = now(), updated_at = now()
             WHERE user_id = $1 AND id = $2 AND revoked_at IS NULL AND expires_at > now()",
        )
        .bind(user.as_uuid())
        .bind(id.as_uuid())
        .execute(&self.pool)
        .await
        .map_err(storage)?;
        Ok(result.rows_affected() > 0)
    }

    async fn unused_clients(
        &self,
        client_ids: &[String],
        grace: TimeDelta,
    ) -> Result<Vec<String>, RepositoryError> {
        let mut tx = self.pool.begin().await.map_err(storage)?;
        sqlx::query(
            "DELETE FROM unused_agent_clients
             WHERE NOT (client_id = ANY($1))
                OR client_id IN (SELECT client_id FROM agent_apps)",
        )
        .bind(client_ids)
        .execute(&mut *tx)
        .await
        .map_err(storage)?;
        sqlx::query(
            "INSERT INTO unused_agent_clients (client_id)
             SELECT DISTINCT id FROM unnest($1::text[]) AS id
             WHERE id NOT IN (SELECT client_id FROM agent_apps)
             ON CONFLICT (client_id) DO NOTHING",
        )
        .bind(client_ids)
        .execute(&mut *tx)
        .await
        .map_err(storage)?;
        let due = sqlx::query_scalar::<_, String>(
            "SELECT client_id FROM unused_agent_clients
             WHERE created_at <= now() - $1 ORDER BY client_id",
        )
        .bind(grace)
        .fetch_all(&mut *tx)
        .await
        .map_err(storage)?;
        tx.commit().await.map_err(storage)?;
        Ok(due)
    }

    async fn key_owner(&self, token: &str) -> Result<Option<(User, AgentKeyId)>, RepositoryError> {
        if !token.starts_with(AGENT_KEY_PREFIX) {
            return Ok(None);
        }
        let key: Option<(Uuid, Uuid)> = sqlx::query_as(
            "UPDATE agent_keys SET last_used_at = CASE
                 WHEN last_used_at IS NULL OR last_used_at < now() - interval '1 minute'
                 THEN now() ELSE last_used_at END
             WHERE token_hash = $1 AND revoked_at IS NULL AND expires_at > now()
             RETURNING user_id, id",
        )
        .bind(sha256(token).as_slice())
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?;
        let Some((user, id)) = key else {
            return Ok(None);
        };
        let owner = sqlx::query_as::<_, UserRow>(
            "SELECT id, display_name, email, locale, default_currency,
                    approved_at IS NOT NULL AS approved
             FROM users WHERE id = $1",
        )
        .bind(user)
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?
        .map(User::try_from)
        .transpose()?;
        Ok(owner.map(|owner| (owner, AgentKeyId::from_uuid(id))))
    }
}

#[cfg(test)]
mod tests;
