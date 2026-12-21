//! `CategoryRepository` adapter: built-in categories and those of each
//! group in `PostgreSQL` (ADR 0005).

use application::ports::{CategoryRepository, RepositoryError, WriteError};
use async_trait::async_trait;
use domain::{
    Category, CategoryIcon, CategoryId, CategoryKind, CategoryName, GroupId, MemberId, UserId,
};
use sqlx::types::Uuid;
use sqlx::{PgConnection, PgPool};

use super::{is_id_taken, missed, storage};

pub struct PgCategoryRepository {
    pool: PgPool,
}

impl PgCategoryRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// The unique index on a group's category names, ignoring case.
const NAME_KEY: &str = "categories_group_id_name_key";

/// The creator shows as their member in the group, also after they left.
const LIST_CATEGORIES: &str = "
    SELECT c.id, c.key, c.name, c.icon, m.id AS created_by, c.version
    FROM categories c
    LEFT JOIN group_members m ON m.group_id = c.group_id AND m.user_id = c.created_by
    WHERE (c.group_id IS NULL OR c.group_id = $1) AND NOT category_deleted($1, c.id)
    ORDER BY c.group_id NULLS FIRST, lower(c.name), c.id";

const FIND_CATEGORY: &str = "
    SELECT c.id, c.key, c.name, c.icon, m.id AS created_by, c.version
    FROM categories c
    LEFT JOIN group_members m ON m.group_id = c.group_id AND m.user_id = c.created_by
    WHERE (c.group_id IS NULL OR c.group_id = $1) AND c.id = $2 AND NOT category_deleted($1, c.id)";

const FIND_BUILT_IN: &str = "
    SELECT id, key, name, icon, NULL::uuid AS created_by, version
    FROM categories WHERE group_id IS NULL AND id = $1";

const INSERT_CATEGORY: &str = "
    WITH inserted AS (
        INSERT INTO categories (id, group_id, name, icon, created_by, updated_by)
        SELECT coalesce($4, uuidv7()), $1, $2, $5, $3, $3
        WHERE EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)
        RETURNING id, group_id, key, name, icon, created_by, version
    )
    SELECT c.id, c.key, c.name, c.icon, m.id AS created_by, c.version
    FROM inserted c
    LEFT JOIN group_members m ON m.group_id = c.group_id AND m.user_id = c.created_by";

const RENAME_CATEGORY: &str = "
    WITH renamed AS (
        UPDATE categories
        SET name = $4, icon = coalesce($6, icon), version = version + 1, updated_at = now(), updated_by = $5
        WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
          AND EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)
        RETURNING id, group_id, key, name, icon, created_by, version
    )
    SELECT c.id, c.key, c.name, c.icon, m.id AS created_by, c.version
    FROM renamed c
    LEFT JOIN group_members m ON m.group_id = c.group_id AND m.user_id = c.created_by";

const DELETE_CATEGORY: &str = "
    UPDATE categories
    SET deleted_at = now(), version = version + 1, updated_at = now(), updated_by = $4
    WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
      AND EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)";

/// Before a built-in category is deleted or restored: expenses being saved
/// hold a share lock on the group (see the migration
/// `built_in_category_deletions`).
const LOCK_GROUP: &str = "
    SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL FOR NO KEY UPDATE";

/// Changes no row if the category is deleted already.
const DELETE_BUILT_IN: &str = "
    INSERT INTO built_in_category_deletions AS d (group_id, category_id, deleted_at, updated_by)
    SELECT $1, c.id, now(), $3 FROM categories c WHERE c.id = $2 AND c.group_id IS NULL
    ON CONFLICT (group_id, category_id) DO UPDATE
    SET deleted_at = now(), updated_at = now(), updated_by = $3
    WHERE d.deleted_at IS NULL";

/// Changes no row if the category is not deleted.
const RESTORE_BUILT_IN: &str = "
    UPDATE built_in_category_deletions
    SET deleted_at = NULL, updated_at = now(), updated_by = $3
    WHERE group_id = $1 AND category_id = $2 AND deleted_at IS NOT NULL";

/// Runs as its own statement after the category is locked by
/// `DELETE_CATEGORY`, or the group by `LOCK_GROUP`, so it also sees
/// expenses saved while it waited for that lock (see the migration
/// `category_rules`).
const CLEAR_FROM_EXPENSES: &str = "
    UPDATE expenses
    SET category_id = NULL, version = version + 1, updated_at = now(), updated_by = $3
    WHERE group_id = $1 AND category_id = $2";

const CATEGORY_VERSION: &str = "
    SELECT c.version FROM categories c JOIN groups g ON g.id = c.group_id
    WHERE c.group_id = $1 AND c.id = $2 AND c.deleted_at IS NULL AND g.deleted_at IS NULL";

#[derive(sqlx::FromRow)]
pub(super) struct CategoryRow {
    id: Uuid,
    key: Option<String>,
    name: Option<String>,
    icon: Option<String>,
    created_by: Option<Uuid>,
    version: i64,
}

impl TryFrom<CategoryRow> for Category {
    type Error = RepositoryError;

    fn try_from(row: CategoryRow) -> Result<Self, Self::Error> {
        let kind = match (row.key, row.name) {
            (Some(key), None) => CategoryKind::BuiltIn { key },
            (None, Some(name)) => CategoryKind::Custom {
                name: CategoryName::parse(&name).map_err(storage)?,
                icon: row
                    .icon
                    .as_deref()
                    .map(CategoryIcon::parse)
                    .transpose()
                    .map_err(storage)?,
            },
            _ => {
                return Err(RepositoryError(
                    "a category needs either a key or a name".into(),
                ));
            }
        };
        Ok(Self {
            id: CategoryId::from_uuid(row.id),
            kind,
            created_by: row.created_by.map(MemberId::from_uuid),
            version: row.version,
        })
    }
}

/// Turns a violation of the unique name index into
/// [`WriteError::CategoryNameTaken`], and a taken ID into
/// [`WriteError::IdTaken`].
fn write_error(error: sqlx::Error) -> WriteError {
    if is_id_taken(&error, "categories_pkey") {
        return WriteError::IdTaken;
    }
    if let sqlx::Error::Database(database) = &error
        && database.constraint() == Some(NAME_KEY)
    {
        return WriteError::CategoryNameTaken;
    }
    WriteError::Storage(storage(error))
}

impl PgCategoryRepository {
    /// See [`CategoryRepository::list`]; inside a transaction or not.
    pub(super) async fn list_in(
        connection: &mut PgConnection,
        group: GroupId,
    ) -> Result<Vec<Category>, RepositoryError> {
        sqlx::query_as::<_, CategoryRow>(LIST_CATEGORIES)
            .bind(group.as_uuid())
            .fetch_all(connection)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Category::try_from)
            .collect()
    }

    /// Runs `change` on a built-in category while no expense of the group
    /// is being saved; `clear` also takes it off the expenses.
    async fn change_built_in(
        &self,
        change: &'static str,
        clear: bool,
        group: GroupId,
        id: CategoryId,
        by: UserId,
    ) -> Result<(), WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        sqlx::query(LOCK_GROUP)
            .bind(group.as_uuid())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(storage)?
            .ok_or(WriteError::NotFound)?;
        for statement in [Some(change), clear.then_some(CLEAR_FROM_EXPENSES)]
            .into_iter()
            .flatten()
        {
            sqlx::query(statement)
                .bind(group.as_uuid())
                .bind(id.as_uuid())
                .bind(by.as_uuid())
                .execute(&mut *transaction)
                .await
                .map_err(storage)?;
        }
        transaction.commit().await.map_err(storage)?;
        Ok(())
    }

    /// Why a write that named `version` found no category.
    async fn missed(&self, group: GroupId, id: CategoryId, version: i64) -> WriteError {
        let current = sqlx::query_scalar(CATEGORY_VERSION)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await;
        match current {
            Ok(current) => missed(current, version, WriteError::VersionConflict),
            Err(error) => WriteError::Storage(storage(error)),
        }
    }
}

#[async_trait]
impl CategoryRepository for PgCategoryRepository {
    async fn list(&self, group: GroupId) -> Result<Vec<Category>, RepositoryError> {
        let mut connection = self.pool.acquire().await.map_err(storage)?;
        Self::list_in(&mut connection, group).await
    }

    async fn find(
        &self,
        group: GroupId,
        id: CategoryId,
    ) -> Result<Option<Category>, RepositoryError> {
        sqlx::query_as::<_, CategoryRow>(FIND_CATEGORY)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(Category::try_from)
            .transpose()
    }

    async fn add(
        &self,
        group: GroupId,
        id: Option<CategoryId>,
        name: &CategoryName,
        icon: Option<&CategoryIcon>,
        by: UserId,
    ) -> Result<Category, WriteError> {
        // No row if the group was deleted since the use case read it.
        let inserted = sqlx::query_as::<_, CategoryRow>(INSERT_CATEGORY)
            .bind(group.as_uuid())
            .bind(name.as_str())
            .bind(by.as_uuid())
            .bind(id.map(CategoryId::as_uuid))
            .bind(icon.map(CategoryIcon::as_str))
            .fetch_optional(&self.pool)
            .await
            .map_err(write_error)?
            .ok_or(WriteError::NotFound)?;
        Ok(inserted.try_into()?)
    }

    async fn rename(
        &self,
        group: GroupId,
        id: CategoryId,
        version: i64,
        name: &CategoryName,
        icon: Option<&CategoryIcon>,
        by: UserId,
    ) -> Result<Category, WriteError> {
        let renamed = sqlx::query_as::<_, CategoryRow>(RENAME_CATEGORY)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(name.as_str())
            .bind(by.as_uuid())
            .bind(icon.map(CategoryIcon::as_str))
            .fetch_optional(&self.pool)
            .await
            .map_err(write_error)?;
        match renamed {
            Some(row) => Ok(row.try_into()?),
            None => Err(self.missed(group, id, version).await),
        }
    }

    async fn delete(
        &self,
        group: GroupId,
        id: CategoryId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        let deleted = sqlx::query(DELETE_CATEGORY)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(by.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?
            .rows_affected();
        if deleted != 1 {
            drop(transaction);
            return Err(self.missed(group, id, version).await);
        }
        sqlx::query(CLEAR_FROM_EXPENSES)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(by.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        transaction.commit().await.map_err(storage)?;
        Ok(())
    }

    async fn find_built_in(&self, id: CategoryId) -> Result<Option<Category>, RepositoryError> {
        sqlx::query_as::<_, CategoryRow>(FIND_BUILT_IN)
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?
            .map(Category::try_from)
            .transpose()
    }

    async fn delete_built_in(
        &self,
        group: GroupId,
        id: CategoryId,
        by: UserId,
    ) -> Result<(), WriteError> {
        self.change_built_in(DELETE_BUILT_IN, true, group, id, by)
            .await
    }

    async fn restore_built_in(
        &self,
        group: GroupId,
        id: CategoryId,
        by: UserId,
    ) -> Result<(), WriteError> {
        self.change_built_in(RESTORE_BUILT_IN, false, group, id, by)
            .await
    }
}

#[cfg(test)]
mod tests;
