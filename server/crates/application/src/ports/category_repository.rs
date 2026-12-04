//! Port: the categories of a group's expenses (ADR 0005).

use async_trait::async_trait;
use domain::{Category, CategoryId, CategoryName, GroupId, UserId};

use crate::ports::{RepositoryError, WriteError};

/// Reads see the built-in categories and the group's own that are not
/// deleted. Writes only touch the group's own, fail with
/// [`WriteError::NotFound`] once the group is deleted, and apply only if
/// the stored version is still the given one, and increase it.
#[async_trait]
pub trait CategoryRepository: Send + Sync {
    /// The built-in categories in a fixed order, then the group's own by
    /// name.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(&self, group: GroupId) -> Result<Vec<Category>, RepositoryError>;

    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(
        &self,
        group: GroupId,
        id: CategoryId,
    ) -> Result<Option<Category>, RepositoryError>;

    /// Stores a new category, with the `id` a client chose or a new one.
    ///
    /// # Errors
    ///
    /// [`WriteError::NotFound`] if the group was deleted,
    /// [`WriteError::CategoryNameTaken`] if another category of the group
    /// has the name, ignoring case, [`WriteError::IdTaken`], or
    /// [`WriteError::Storage`].
    async fn add(
        &self,
        group: GroupId,
        id: Option<CategoryId>,
        name: &CategoryName,
        by: UserId,
    ) -> Result<Category, WriteError>;

    /// # Errors
    ///
    /// [`WriteError::CategoryNameTaken`] as for [`CategoryRepository::add`],
    /// else see [`WriteError`].
    async fn rename(
        &self,
        group: GroupId,
        id: CategoryId,
        version: i64,
        name: &CategoryName,
        by: UserId,
    ) -> Result<Category, WriteError>;

    /// Marks the category as deleted and, in the same transaction, removes
    /// it from every expense that used it; those expenses get a new
    /// version.
    ///
    /// # Errors
    ///
    /// See [`WriteError`].
    async fn delete(
        &self,
        group: GroupId,
        id: CategoryId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError>;
}
