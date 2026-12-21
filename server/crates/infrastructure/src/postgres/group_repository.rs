//! `GroupRepository` adapter: groups and members in `PostgreSQL`.

use application::ports::{
    GroupRepository, GroupSummary, GroupWithMembers, NewGroup, RepositoryError, WriteError,
};
use async_trait::async_trait;
use domain::{
    AgentAccess, CategoryIcon, CategoryId, Currency, Group, GroupId, GroupPermissions, Member,
    MemberId, Name, Role, User, UserId,
};
use sqlx::types::Uuid;
use sqlx::{PgConnection, PgPool, Postgres, Transaction};

use super::{corrupt, is_id_taken, missed, storage};

pub struct PgGroupRepository {
    pool: PgPool,
}

impl PgGroupRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Raised by the trigger that keeps an owner in every group.
const OWNER_REQUIRED: &str = "group_members_owner_required";

const SELECT_GROUP: &str = "
    SELECT id, name, base_currency, members_can_invite, members_can_manage_members,
           members_can_edit_all_entries, ai_access, version
    FROM groups WHERE id = $1 AND deleted_at IS NULL";

const INSERT_GROUP: &str = "
    INSERT INTO groups (id, name, base_currency, members_can_invite, members_can_manage_members,
                        members_can_edit_all_entries, ai_access, created_by,
                        updated_by)
    VALUES (coalesce($7, uuidv7()), $1, $2, $3, $4, $5, $8, $6, $6)
    RETURNING id";

const INSERT_OWNER: &str = "
    INSERT INTO group_members (id, group_id, user_id, role, created_by, updated_by)
    VALUES (coalesce($3, uuidv7()), $1, $2, 'owner', $2, $2)";

/// A category the group starts with: the host's have no creator.
const INSERT_CATEGORY: &str = "
    INSERT INTO categories (id, group_id, name, icon, template, created_by, updated_by)
    VALUES (coalesce($1, uuidv7()), $2, $3, $4, $5, $6, $6)";

/// With the user's net balance, added up like the balances of
/// `PgBalanceRepository`: payers get the expense, participants owe their
/// share, senders get the payment, receivers owe it.
const LIST_FOR_USER: &str = "
    SELECT g.id, g.name, g.base_currency, g.members_can_invite, g.members_can_manage_members,
           g.members_can_edit_all_entries, g.ai_access, g.version, m.role,
           (SELECT coalesce(sum(amount), 0)::bigint FROM (
                SELECT p.base_amount
                FROM expense_payers p JOIN expenses e ON e.id = p.expense_id
                WHERE p.group_id = g.id AND p.member_id = m.id AND e.deleted_at IS NULL
                UNION ALL
                SELECT -s.base_amount
                FROM expense_shares s JOIN expenses e ON e.id = s.expense_id
                WHERE s.group_id = g.id AND s.member_id = m.id AND e.deleted_at IS NULL
                UNION ALL
                SELECT t.base_amount FROM settlements t
                WHERE t.group_id = g.id AND t.from_member_id = m.id AND t.deleted_at IS NULL
                UNION ALL
                SELECT -t.base_amount FROM settlements t
                WHERE t.group_id = g.id AND t.to_member_id = m.id AND t.deleted_at IS NULL
           ) AS movements (amount)) AS balance
    FROM groups g JOIN group_members m ON m.group_id = g.id
    WHERE m.user_id = $1 AND m.deleted_at IS NULL AND g.deleted_at IS NULL
    ORDER BY g.name, g.id";

/// Users' members show the name from their account.
const SELECT_MEMBERS: &str = "
    SELECT m.id, m.user_id, coalesce(m.display_name, u.display_name) AS display_name,
           m.role, m.version
    FROM group_members m LEFT JOIN users u ON u.id = m.user_id
    WHERE m.group_id = $1 AND m.deleted_at IS NULL
    ORDER BY m.id";

/// Removed members who pay or share in an expense or payment that is
/// not deleted (ADR 0005).
const SELECT_REMOVED_MEMBERS: &str = "
    SELECT m.id, m.user_id, coalesce(m.display_name, u.display_name) AS display_name,
           m.role, m.version
    FROM group_members m LEFT JOIN users u ON u.id = m.user_id
    WHERE m.group_id = $1 AND m.deleted_at IS NOT NULL AND (
        EXISTS (
            SELECT 1 FROM expense_payers p JOIN expenses e ON e.id = p.expense_id
            WHERE p.group_id = m.group_id AND p.member_id = m.id AND e.deleted_at IS NULL)
        OR EXISTS (
            SELECT 1 FROM expense_shares s JOIN expenses e ON e.id = s.expense_id
            WHERE s.group_id = m.group_id AND s.member_id = m.id AND e.deleted_at IS NULL)
        OR EXISTS (
            SELECT 1 FROM settlements t
            WHERE t.group_id = m.group_id AND t.deleted_at IS NULL
              AND m.id IN (t.from_member_id, t.to_member_id)))
    ORDER BY m.id";

/// Taken before `UPDATE_GROUP`, so its check for expenses runs after
/// expenses being saved are committed: they hold a share lock on the
/// group (see `PgExpenseRepository`). In one statement, the check would
/// use a snapshot from before the wait.
const LOCK_GROUP: &str = "SELECT 1 FROM groups WHERE id = $1 FOR UPDATE";

/// The base currency only changes while the group has no expenses or
/// payments: their converted amounts are in the old one (ADR 0003). Invites
/// of members who are not owners are revoked for good when members may no
/// longer invite, and personal ones also when members may no longer manage
/// members (ADR 0004).
const UPDATE_GROUP: &str = "
    WITH updated AS (
        UPDATE groups
        SET name = $3, base_currency = $4, members_can_invite = $5,
            members_can_manage_members = $6, members_can_edit_all_entries = $7,
            ai_access = $9, version = version + 1, updated_at = now(), updated_by = $8
        WHERE id = $1 AND version = $2 AND deleted_at IS NULL
          AND (base_currency = $4 OR NOT (
              EXISTS (SELECT 1 FROM expenses WHERE group_id = $1 AND deleted_at IS NULL)
              OR EXISTS (SELECT 1 FROM settlements WHERE group_id = $1 AND deleted_at IS NULL)))
        RETURNING id, name, base_currency, members_can_invite, members_can_manage_members,
                  members_can_edit_all_entries, ai_access, version
    ), revoked AS (
        UPDATE invites i
        SET revoked_at = now(), revoked_by = $8, updated_at = now()
        WHERE i.group_id = $1 AND i.revoked_at IS NULL
          AND (NOT $5::boolean OR (NOT $6::boolean AND i.placeholder_id IS NOT NULL))
          AND EXISTS (SELECT 1 FROM updated)
          AND NOT EXISTS (
              SELECT 1 FROM group_members m
              WHERE m.group_id = $1 AND m.user_id = i.created_by
                AND m.role = 'owner' AND m.deleted_at IS NULL)
    )
    SELECT * FROM updated";

const DELETE_GROUP: &str = "
    UPDATE groups
    SET deleted_at = now(), version = version + 1, updated_at = now(), updated_by = $3
    WHERE id = $1 AND version = $2 AND deleted_at IS NULL";

const GROUP_VERSION: &str = "SELECT version FROM groups WHERE id = $1 AND deleted_at IS NULL";

const INSERT_PLACEHOLDER: &str = "
    INSERT INTO group_members (id, group_id, display_name, created_by, updated_by)
    SELECT coalesce($4, uuidv7()), $1, $2, $3, $3
    WHERE EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)
    RETURNING id, user_id, display_name, role, version";

/// Users' names come from their account, so only placeholders keep one.
/// A member who may no longer create an invite loses it for good
/// (ADR 0004).
const UPDATE_MEMBER: &str = "
    WITH updated AS (
        UPDATE group_members
        SET display_name = CASE WHEN user_id IS NULL THEN $4 ELSE display_name END,
            role = $5, version = version + 1, updated_at = now(), updated_by = $6
        WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
        RETURNING id, user_id, display_name, role, version
    ), revoked AS (
        UPDATE invites
        SET revoked_at = now(), revoked_by = $6, updated_at = now()
        WHERE group_id = $1 AND revoked_at IS NULL
          AND created_by IN (SELECT user_id FROM updated WHERE role = 'member')
          AND EXISTS (
              SELECT 1 FROM groups
              WHERE id = $1 AND (NOT members_can_invite
                  OR (NOT members_can_manage_members AND invites.placeholder_id IS NOT NULL)))
    )
    SELECT updated.id, updated.user_id,
           coalesce(updated.display_name, users.display_name) AS display_name,
           updated.role, updated.version
    FROM updated LEFT JOIN users ON users.id = updated.user_id";

/// A user who joins again gets the row back as an ordinary member. Their
/// invites are revoked for good (ADR 0004).
const REMOVE_MEMBER: &str = "
    WITH removed AS (
        UPDATE group_members
        SET deleted_at = now(), role = 'member', version = version + 1,
            updated_at = now(), updated_by = $4
        WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
        RETURNING user_id
    ), revoked AS (
        UPDATE invites
        SET revoked_at = now(), revoked_by = $4, updated_at = now()
        WHERE group_id = $1 AND revoked_at IS NULL
          AND created_by IN (SELECT user_id FROM removed)
    )
    SELECT count(*) FROM removed";

const MEMBER_VERSION: &str = "
    SELECT version FROM group_members
    WHERE group_id = $1 AND id = $2 AND deleted_at IS NULL";

// One flag per permission column; see `domain::GroupPermissions`.
#[allow(clippy::struct_excessive_bools)]
#[derive(sqlx::FromRow)]
struct GroupRow {
    id: Uuid,
    name: String,
    base_currency: String,
    members_can_invite: bool,
    members_can_manage_members: bool,
    members_can_edit_all_entries: bool,
    ai_access: String,
    version: i64,
}

impl TryFrom<GroupRow> for Group {
    type Error = RepositoryError;

    fn try_from(row: GroupRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: GroupId::from_uuid(row.id),
            name: Name::parse(&row.name).map_err(storage)?,
            base_currency: Currency::from_code(&row.base_currency).map_err(storage)?,
            permissions: GroupPermissions {
                members_can_invite: row.members_can_invite,
                members_can_manage_members: row.members_can_manage_members,
                members_can_edit_all_entries: row.members_can_edit_all_entries,
                ai_access: AgentAccess::parse(&row.ai_access)
                    .map_err(|_| corrupt("unknown agent access"))?,
            },
            version: row.version,
        })
    }
}

#[derive(sqlx::FromRow)]
struct SummaryRow {
    #[sqlx(flatten)]
    group: GroupRow,
    role: String,
    balance: i64,
}

#[derive(sqlx::FromRow)]
struct MemberRow {
    id: Uuid,
    user_id: Option<Uuid>,
    display_name: String,
    role: String,
    version: i64,
}

impl TryFrom<MemberRow> for Member {
    type Error = RepositoryError;

    fn try_from(row: MemberRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: MemberId::from_uuid(row.id),
            user: row.user_id.map(UserId::from_uuid),
            display_name: row.display_name,
            role: role(&row.role)?,
            version: row.version,
        })
    }
}

pub(super) fn role(value: &str) -> Result<Role, RepositoryError> {
    match value {
        "owner" => Ok(Role::Owner),
        "member" => Ok(Role::Member),
        other => Err(RepositoryError(
            format!("unknown member role {other:?}").into(),
        )),
    }
}

const fn role_value(role: Role) -> &'static str {
    match role {
        Role::Owner => "owner",
        Role::Member => "member",
    }
}

/// Turns the owner trigger's error into [`WriteError::LastOwner`].
fn write_error(error: sqlx::Error) -> WriteError {
    if let sqlx::Error::Database(database) = &error
        && database.constraint() == Some(OWNER_REQUIRED)
    {
        return WriteError::LastOwner;
    }
    WriteError::Storage(storage(error))
}

impl PgGroupRepository {
    pub(super) async fn find_in(
        transaction: &mut Transaction<'_, Postgres>,
        id: GroupId,
    ) -> Result<Option<GroupWithMembers>, RepositoryError> {
        let group = sqlx::query_as::<_, GroupRow>(SELECT_GROUP)
            .bind(id.as_uuid())
            .fetch_optional(&mut **transaction)
            .await
            .map_err(storage)?;
        let Some(group) = group else {
            return Ok(None);
        };
        let members = sqlx::query_as::<_, MemberRow>(SELECT_MEMBERS)
            .bind(id.as_uuid())
            .fetch_all(&mut **transaction)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Member::try_from)
            .collect::<Result<_, _>>()?;
        Ok(Some(GroupWithMembers {
            group: group.try_into()?,
            members,
        }))
    }

    /// See [`GroupRepository::removed_members`]; inside a transaction or
    /// not.
    pub(super) async fn removed_members_in(
        connection: &mut PgConnection,
        id: GroupId,
    ) -> Result<Vec<Member>, RepositoryError> {
        sqlx::query_as::<_, MemberRow>(SELECT_REMOVED_MEMBERS)
            .bind(id.as_uuid())
            .fetch_all(connection)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Member::try_from)
            .collect()
    }
}

#[async_trait]
impl GroupRepository for PgGroupRepository {
    async fn create(&self, group: &NewGroup, owner: &User) -> Result<GroupWithMembers, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        let id: Uuid = sqlx::query_scalar(INSERT_GROUP)
            .bind(group.name.as_str())
            .bind(group.base_currency.code())
            .bind(group.permissions.members_can_invite)
            .bind(group.permissions.members_can_manage_members)
            .bind(group.permissions.members_can_edit_all_entries)
            .bind(owner.id.as_uuid())
            .bind(group.id.map(GroupId::as_uuid))
            .bind(group.permissions.ai_access.as_str())
            .fetch_one(&mut *transaction)
            .await
            .map_err(|error| id_taken_or_storage(error, "groups_pkey"))?;
        sqlx::query(INSERT_OWNER)
            .bind(id)
            .bind(owner.id.as_uuid())
            .bind(group.owner_member.map(MemberId::as_uuid))
            .execute(&mut *transaction)
            .await
            .map_err(|error| id_taken_or_storage(error, "group_members_pkey"))?;
        for category in &group.categories {
            let creator = category.template.is_none().then_some(owner.id.as_uuid());
            sqlx::query(INSERT_CATEGORY)
                .bind(category.id.map(CategoryId::as_uuid))
                .bind(id)
                .bind(category.name.as_str())
                .bind(category.icon.as_ref().map(CategoryIcon::as_str))
                .bind(category.template.as_deref())
                .bind(creator)
                .execute(&mut *transaction)
                .await
                .map_err(super::category_repository::write_error)?;
        }
        let created = Self::find_in(&mut transaction, GroupId::from_uuid(id)).await?;
        transaction.commit().await.map_err(storage)?;
        created.ok_or_else(|| RepositoryError("group missing after insert".into()).into())
    }

    async fn list_for_user(&self, user: UserId) -> Result<Vec<GroupSummary>, RepositoryError> {
        sqlx::query_as::<_, SummaryRow>(LIST_FOR_USER)
            .bind(user.as_uuid())
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(|row| {
                Ok(GroupSummary {
                    balance: row.balance,
                    role: role(&row.role)?,
                    group: row.group.try_into()?,
                })
            })
            .collect()
    }

    async fn find(&self, id: GroupId) -> Result<Option<GroupWithMembers>, RepositoryError> {
        // Group and members from the same snapshot.
        let mut transaction = self
            .pool
            .begin_with("BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
            .await
            .map_err(storage)?;
        let found = Self::find_in(&mut transaction, id).await?;
        transaction.commit().await.map_err(storage)?;
        Ok(found)
    }

    async fn removed_members(&self, id: GroupId) -> Result<Vec<Member>, RepositoryError> {
        let mut connection = self.pool.acquire().await.map_err(storage)?;
        Self::removed_members_in(&mut connection, id).await
    }

    async fn update(&self, group: &Group, by: UserId) -> Result<Group, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        sqlx::query(LOCK_GROUP)
            .bind(group.id.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        let updated = sqlx::query_as::<_, GroupRow>(UPDATE_GROUP)
            .bind(group.id.as_uuid())
            .bind(group.version)
            .bind(group.name.as_str())
            .bind(group.base_currency.code())
            .bind(group.permissions.members_can_invite)
            .bind(group.permissions.members_can_manage_members)
            .bind(group.permissions.members_can_edit_all_entries)
            .bind(by.as_uuid())
            .bind(group.permissions.ai_access.as_str())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(write_error)?;
        if let Some(row) = updated {
            transaction.commit().await.map_err(storage)?;
            return Ok(row.try_into()?);
        }
        let current = sqlx::query_scalar(GROUP_VERSION)
            .bind(group.id.as_uuid())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(storage)?;
        Err(missed(current, group.version, WriteError::HasEntries))
    }

    async fn delete(&self, id: GroupId, version: i64, by: UserId) -> Result<(), WriteError> {
        let deleted = sqlx::query(DELETE_GROUP)
            .bind(id.as_uuid())
            .bind(version)
            .bind(by.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(write_error)?
            .rows_affected();
        if deleted == 1 {
            return Ok(());
        }
        let current = sqlx::query_scalar(GROUP_VERSION)
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        Err(missed(current, version, WriteError::VersionConflict))
    }

    async fn add_placeholder(
        &self,
        group: GroupId,
        id: Option<MemberId>,
        name: &Name,
        by: UserId,
    ) -> Result<Member, WriteError> {
        // No row if the group was deleted since the use case read it.
        let inserted = sqlx::query_as::<_, MemberRow>(INSERT_PLACEHOLDER)
            .bind(group.as_uuid())
            .bind(name.as_str())
            .bind(by.as_uuid())
            .bind(id.map(MemberId::as_uuid))
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| id_taken_or_storage(error, "group_members_pkey"))?
            .ok_or(WriteError::NotFound)?;
        Ok(inserted.try_into()?)
    }

    async fn update_member(
        &self,
        group: GroupId,
        member: &Member,
        by: UserId,
    ) -> Result<Member, WriteError> {
        let updated = sqlx::query_as::<_, MemberRow>(UPDATE_MEMBER)
            .bind(group.as_uuid())
            .bind(member.id.as_uuid())
            .bind(member.version)
            .bind(&member.display_name)
            .bind(role_value(member.role))
            .bind(by.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(write_error)?;
        if let Some(row) = updated {
            return Ok(row.try_into()?);
        }
        let current = sqlx::query_scalar(MEMBER_VERSION)
            .bind(group.as_uuid())
            .bind(member.id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        Err(missed(current, member.version, WriteError::VersionConflict))
    }

    async fn remove_member(
        &self,
        group: GroupId,
        member: MemberId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError> {
        let removed: i64 = sqlx::query_scalar(REMOVE_MEMBER)
            .bind(group.as_uuid())
            .bind(member.as_uuid())
            .bind(version)
            .bind(by.as_uuid())
            .fetch_one(&self.pool)
            .await
            .map_err(write_error)?;
        if removed == 1 {
            return Ok(());
        }
        let current = sqlx::query_scalar(MEMBER_VERSION)
            .bind(group.as_uuid())
            .bind(member.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        Err(missed(current, version, WriteError::VersionConflict))
    }
}

#[cfg(test)]
mod tests;

/// [`WriteError::IdTaken`] if `error` violates the primary key `key`.
fn id_taken_or_storage(error: sqlx::Error, key: &str) -> WriteError {
    if is_id_taken(&error, key) {
        WriteError::IdTaken
    } else {
        WriteError::Storage(storage(error))
    }
}
