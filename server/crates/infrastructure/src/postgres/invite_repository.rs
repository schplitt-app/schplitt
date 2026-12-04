//! `InviteRepository` adapter: invites in `PostgreSQL` (ADR 0004). Only the
//! SHA-256 hash of a token is stored.

use application::ports::{
    CreatedInvite, InviteRepository, InviteToken, JoinError, Membership, RepositoryError,
    WriteError,
};
use async_trait::async_trait;
use chrono::{DateTime, Utc};
use domain::{GroupId, Invite, InviteId, MaxUses, MemberId, NewInvite, User, UserId};
use sqlx::types::Uuid;
use sqlx::{PgPool, Postgres, Transaction};

use super::storage;
use crate::random_token::{random_token, sha256};

pub struct PgInviteRepository {
    pool: PgPool,
}

impl PgInviteRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// Deletes invites that are no longer live and returns how many. Nothing
    /// shows or refers to them, and an unknown token is answered like a
    /// dead one, so they only take up room.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn delete_dead(&self) -> Result<u64, RepositoryError> {
        let result = sqlx::query(DELETE_DEAD)
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(result.rows_affected())
    }
}

/// The columns of an invite, for `concat!`.
macro_rules! columns {
    () => {
        "i.id, i.group_id, i.created_by, i.placeholder_id, i.max_uses, i.uses, i.created_at,
         i.expires_at"
    };
}

/// Not expired, used up or revoked, and the group is not deleted; for
/// `concat!`.
macro_rules! live {
    () => {
        "i.revoked_at IS NULL AND i.expires_at > now()
         AND (i.max_uses IS NULL OR i.uses < i.max_uses)
         AND EXISTS (SELECT 1 FROM groups g WHERE g.id = i.group_id AND g.deleted_at IS NULL)"
    };
}

const DELETE_DEAD: &str = concat!("DELETE FROM invites i WHERE NOT (", live!(), ")");

const LIST_LIVE: &str = concat!(
    "SELECT ",
    columns!(),
    " FROM invites i WHERE i.group_id = $1 AND ",
    live!(),
    " ORDER BY i.id"
);

const FIND: &str = concat!(
    "SELECT ",
    columns!(),
    " FROM invites i WHERE i.group_id = $1 AND i.id = $2 AND i.revoked_at IS NULL"
);

const FIND_LIVE_BY_TOKEN: &str = concat!(
    "SELECT ",
    columns!(),
    " FROM invites i WHERE i.token_hash = $1 AND ",
    live!()
);

/// Locks the invite, so concurrent accepts of one invite take turns and
/// the last use cannot be counted twice.
const COUNT_USE: &str = concat!(
    "UPDATE invites i SET uses = uses + 1, updated_at = now() WHERE i.id = $1 AND ",
    live!(),
    " RETURNING i.id"
);

/// Only for a group that is not deleted, and a personal invite only for a
/// placeholder that is still one.
const INSERT_INVITE: &str = "
    INSERT INTO invites AS i (group_id, token_hash, expires_at, max_uses, placeholder_id, created_by)
    SELECT $1, $2, now() + $3 * interval '1 hour', $4, $5, $6
    WHERE EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)
      AND ($5::uuid IS NULL OR EXISTS (
          SELECT 1 FROM group_members
          WHERE group_id = $1 AND id = $5 AND user_id IS NULL AND deleted_at IS NULL))
    RETURNING i.id, i.group_id, i.created_by, i.placeholder_id, i.max_uses, i.uses,
              i.created_at, i.expires_at";

const REVOKE: &str = "
    UPDATE invites
    SET revoked_at = now(), revoked_by = $3, updated_at = now()
    WHERE group_id = $1 AND id = $2 AND revoked_at IS NULL";

/// Any member the user has or had in the group.
const USER_MEMBER: &str = "
    SELECT id, deleted_at IS NULL AS active FROM group_members
    WHERE group_id = $1 AND user_id = $2";

/// The member then shows the name from the user's account.
const CLAIM_PLACEHOLDER: &str = "
    UPDATE group_members
    SET user_id = $3, display_name = NULL, version = version + 1,
        updated_at = now(), updated_by = $3
    WHERE group_id = $1 AND id = $2 AND user_id IS NULL AND deleted_at IS NULL
    RETURNING id";

/// A user who left gets their row back as an ordinary member; no row
/// means the user is an active member already.
const ADD_USER: &str = "
    INSERT INTO group_members (group_id, user_id, created_by, updated_by)
    VALUES ($1, $2, $2, $2)
    ON CONFLICT (group_id, user_id) DO UPDATE
    SET deleted_at = NULL, role = 'member', version = group_members.version + 1,
        updated_at = now(), updated_by = EXCLUDED.updated_by
    WHERE group_members.deleted_at IS NOT NULL
    RETURNING id";

#[derive(sqlx::FromRow)]
struct InviteRow {
    id: Uuid,
    group_id: Uuid,
    created_by: Option<Uuid>,
    placeholder_id: Option<Uuid>,
    max_uses: Option<i32>,
    uses: i32,
    created_at: DateTime<Utc>,
    expires_at: DateTime<Utc>,
}

impl TryFrom<InviteRow> for Invite {
    type Error = RepositoryError;

    fn try_from(row: InviteRow) -> Result<Self, Self::Error> {
        let max_uses = row
            .max_uses
            .map(|max| {
                let max = u32::try_from(max).map_err(storage)?;
                MaxUses::new(max).map_err(storage)
            })
            .transpose()?;
        Ok(Self {
            id: InviteId::from_uuid(row.id),
            group: GroupId::from_uuid(row.group_id),
            created_by: row.created_by.map(UserId::from_uuid),
            placeholder: row.placeholder_id.map(MemberId::from_uuid),
            max_uses,
            uses: u32::try_from(row.uses).map_err(storage)?,
            created_at: row.created_at,
            expires_at: row.expires_at,
        })
    }
}

#[derive(sqlx::FromRow)]
struct UserMemberRow {
    id: Uuid,
    active: bool,
}

/// What joining did, before the transaction ends.
enum Outcome {
    Joined(Uuid),
    /// The user is an active member already, with this member: undo the
    /// counted use.
    AlreadyActive(Uuid),
}

impl PgInviteRepository {
    async fn join_in(
        transaction: &mut Transaction<'_, Postgres>,
        invite: &Invite,
        user: UserId,
    ) -> Result<Outcome, JoinError> {
        let counted: Option<Uuid> = sqlx::query_scalar(COUNT_USE)
            .bind(invite.id.as_uuid())
            .fetch_optional(&mut **transaction)
            .await
            .map_err(storage)?;
        if counted.is_none() {
            return Err(JoinError::Unusable);
        }
        let group = invite.group.as_uuid();
        let existing = sqlx::query_as::<_, UserMemberRow>(USER_MEMBER)
            .bind(group)
            .bind(user.as_uuid())
            .fetch_optional(&mut **transaction)
            .await
            .map_err(storage)?;

        if let Some(placeholder) = invite.placeholder {
            if existing.is_some() {
                return Err(JoinError::AlreadyMember);
            }
            let claimed: Option<Uuid> = sqlx::query_scalar(CLAIM_PLACEHOLDER)
                .bind(group)
                .bind(placeholder.as_uuid())
                .bind(user.as_uuid())
                .fetch_optional(&mut **transaction)
                .await
                .map_err(join_error)?;
            return claimed.map(Outcome::Joined).ok_or(JoinError::Unusable);
        }

        if let Some(member) = existing.filter(|member| member.active) {
            return Ok(Outcome::AlreadyActive(member.id));
        }
        let added: Option<Uuid> = sqlx::query_scalar(ADD_USER)
            .bind(group)
            .bind(user.as_uuid())
            .fetch_optional(&mut **transaction)
            .await
            .map_err(storage)?;
        if let Some(added) = added {
            return Ok(Outcome::Joined(added));
        }
        // The user joined at the same moment by another invite; this
        // statement sees their committed member.
        sqlx::query_as::<_, UserMemberRow>(USER_MEMBER)
            .bind(group)
            .bind(user.as_uuid())
            .fetch_optional(&mut **transaction)
            .await
            .map_err(storage)?
            .map(|member| Outcome::AlreadyActive(member.id))
            .ok_or(JoinError::Unusable)
    }
}

/// A user who joined the group at the same moment by another invite
/// holds the unique (group, user) pair already.
fn join_error(error: sqlx::Error) -> JoinError {
    if let sqlx::Error::Database(database) = &error
        && database.is_unique_violation()
    {
        return JoinError::AlreadyMember;
    }
    JoinError::Storage(storage(error))
}

#[async_trait]
impl InviteRepository for PgInviteRepository {
    async fn create(
        &self,
        group: GroupId,
        invite: &NewInvite,
        by: UserId,
    ) -> Result<CreatedInvite, WriteError> {
        let token = random_token();
        let max_uses = invite
            .max_uses()
            .map(|max| i32::try_from(max.get()))
            .transpose()
            .map_err(storage)?;
        let row = sqlx::query_as::<_, InviteRow>(INSERT_INVITE)
            .bind(group.as_uuid())
            .bind(sha256(&token).as_slice())
            .bind(i64::from(invite.lifetime().hours()))
            .bind(max_uses)
            .bind(invite.placeholder().map(MemberId::as_uuid))
            .bind(by.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .ok_or(WriteError::NotFound)?;
        Ok(CreatedInvite {
            invite: row.try_into()?,
            token: InviteToken::new(token),
        })
    }

    async fn list_live(&self, group: GroupId) -> Result<Vec<Invite>, RepositoryError> {
        sqlx::query_as::<_, InviteRow>(LIST_LIVE)
            .bind(group.as_uuid())
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Invite::try_from)
            .collect()
    }

    async fn find(&self, group: GroupId, id: InviteId) -> Result<Option<Invite>, RepositoryError> {
        sqlx::query_as::<_, InviteRow>(FIND)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(Invite::try_from)
            .transpose()
    }

    async fn revoke(&self, group: GroupId, id: InviteId, by: UserId) -> Result<(), WriteError> {
        let revoked = sqlx::query(REVOKE)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(by.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?
            .rows_affected();
        if revoked == 1 {
            Ok(())
        } else {
            Err(WriteError::NotFound)
        }
    }

    async fn find_live_by_token(&self, token: &str) -> Result<Option<Invite>, RepositoryError> {
        sqlx::query_as::<_, InviteRow>(FIND_LIVE_BY_TOKEN)
            .bind(sha256(token).as_slice())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(Invite::try_from)
            .transpose()
    }

    async fn join(&self, invite: &Invite, user: &User) -> Result<Membership, JoinError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        let (member, joined) = match Self::join_in(&mut transaction, invite, user.id).await {
            Ok(Outcome::Joined(member)) => {
                transaction.commit().await.map_err(storage)?;
                (member, true)
            }
            Ok(Outcome::AlreadyActive(member)) => {
                transaction.rollback().await.map_err(storage)?;
                (member, false)
            }
            Err(error) => {
                transaction.rollback().await.map_err(storage)?;
                return Err(error);
            }
        };
        Ok(Membership {
            group: invite.group,
            member: MemberId::from_uuid(member),
            joined,
        })
    }
}

#[cfg(test)]
mod tests;
