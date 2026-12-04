//! `AccountRepository` adapter: deleting a user's account in `PostgreSQL`
//! (ADR 0004).

use application::ports::{
    AccountRepository, AccountWriteError, BeforeCommit, ProviderIdentity, RepositoryError,
};
use async_trait::async_trait;
use domain::{GroupId, UserId};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::storage;

pub struct PgAccountRepository {
    pool: PgPool,
}

impl PgAccountRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

const SELECT_IDENTITY: &str = "SELECT issuer, subject FROM users WHERE id = $1";

/// Two deletions of the same account wait for each other.
const LOCK_USER: &str = "SELECT 1 FROM users WHERE id = $1 FOR UPDATE";

/// Only groups where nobody else with an account is a member, checked
/// again here: someone may have joined since the use case looked. Such a
/// group stays, and turning the user into a placeholder then fails if
/// they were its only owner.
const DELETE_GROUPS: &str = "
    UPDATE groups g
    SET deleted_at = now(), version = version + 1, updated_at = now(), updated_by = $1
    WHERE g.id = ANY($2) AND g.deleted_at IS NULL AND NOT EXISTS (
        SELECT 1 FROM group_members m
        WHERE m.group_id = g.id AND m.deleted_at IS NULL
          AND m.user_id IS NOT NULL AND m.user_id <> $1)";

/// As when a member leaves (ADR 0004).
const REVOKE_INVITES: &str = "
    UPDATE invites SET revoked_at = now(), revoked_by = $1, updated_at = now()
    WHERE created_by = $1 AND revoked_at IS NULL";

/// Placeholders cannot mute; without devices it would mean nothing.
const UNMUTE: &str = "
    DELETE FROM muted_groups mg USING group_members m
    WHERE mg.group_id = m.group_id AND mg.member_id = m.id AND m.user_id = $1";

/// Current and past memberships keep the user's name; placeholders are
/// always members (ADR 0004).
const TO_PLACEHOLDERS: &str = "
    UPDATE group_members m
    SET display_name = u.display_name, user_id = NULL, role = 'member',
        version = m.version + 1, updated_at = now(), updated_by = $1
    FROM users u WHERE u.id = m.user_id AND m.user_id = $1";

/// Sessions, devices and processed mutations go with it (ON DELETE
/// CASCADE); `created_by` and `updated_by` elsewhere become NULL.
const DELETE_USER: &str = "DELETE FROM users WHERE id = $1";

/// Runs the deferred triggers of the activity log now, so that nothing can
/// fail at the commit after the account at the provider is gone.
const CHECK_NOW: &str = "SET CONSTRAINTS ALL IMMEDIATE";

#[derive(sqlx::FromRow)]
struct IdentityRow {
    issuer: String,
    subject: String,
}

#[async_trait]
impl AccountRepository for PgAccountRepository {
    async fn identity(&self, user: UserId) -> Result<Option<ProviderIdentity>, RepositoryError> {
        Ok(sqlx::query_as::<_, IdentityRow>(SELECT_IDENTITY)
            .bind(user.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(|row| ProviderIdentity {
                issuer: row.issuer,
                subject: row.subject,
            }))
    }

    async fn delete(
        &self,
        user: UserId,
        alone_in: &[GroupId],
        before_commit: BeforeCommit<'_>,
    ) -> Result<(), AccountWriteError> {
        let user = user.as_uuid();
        let groups: Vec<Uuid> = alone_in.iter().map(|group| group.as_uuid()).collect();
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        sqlx::query(LOCK_USER)
            .bind(user)
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        sqlx::query(DELETE_GROUPS)
            .bind(user)
            .bind(&groups)
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        for statement in [REVOKE_INVITES, UNMUTE, TO_PLACEHOLDERS, DELETE_USER] {
            sqlx::query(statement)
                .bind(user)
                .execute(&mut *transaction)
                .await
                .map_err(write_error)?;
        }
        sqlx::query(CHECK_NOW)
            .execute(&mut *transaction)
            .await
            .map_err(write_error)?;
        before_commit.await?;
        transaction.commit().await.map_err(storage)?;
        Ok(())
    }
}

/// A group left without an owner changed since the use case looked.
fn write_error(error: sqlx::Error) -> AccountWriteError {
    match &error {
        sqlx::Error::Database(database)
            if database.constraint() == Some("group_members_owner_required") =>
        {
            AccountWriteError::GroupChanged
        }
        _ => AccountWriteError::Storage(storage(error)),
    }
}

#[cfg(test)]
mod tests;
