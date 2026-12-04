//! `MutedGroupRepository` adapter for `PostgreSQL` (ADR 0008).

use application::ports::{MutedGroupRepository, RepositoryError};
use async_trait::async_trait;
use domain::{GroupId, MemberId};
use sqlx::PgPool;

use super::storage;

pub struct PgMutedGroupRepository {
    pool: PgPool,
}

impl PgMutedGroupRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl MutedGroupRepository for PgMutedGroupRepository {
    async fn is_muted(&self, group: GroupId, member: MemberId) -> Result<bool, RepositoryError> {
        sqlx::query_scalar(
            "SELECT EXISTS (SELECT FROM muted_groups WHERE group_id = $1 AND member_id = $2)",
        )
        .bind(group.as_uuid())
        .bind(member.as_uuid())
        .fetch_one(&self.pool)
        .await
        .map_err(storage)
    }

    async fn set_muted(
        &self,
        group: GroupId,
        member: MemberId,
        muted: bool,
    ) -> Result<(), RepositoryError> {
        let statement = if muted {
            "INSERT INTO muted_groups (group_id, member_id) VALUES ($1, $2) ON CONFLICT DO NOTHING"
        } else {
            "DELETE FROM muted_groups WHERE group_id = $1 AND member_id = $2"
        };
        sqlx::query(statement)
            .bind(group.as_uuid())
            .bind(member.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(())
    }
}

#[cfg(test)]
mod tests;
