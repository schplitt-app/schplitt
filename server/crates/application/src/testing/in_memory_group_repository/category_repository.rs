//! The categories of [`InMemoryGroupRepository`]: two built-in ones,
//! [`GROCERIES`] and [`OTHER`], with the IDs the database uses, and those
//! the groups add.

use async_trait::async_trait;
use domain::{
    Category, CategoryIcon, CategoryId, CategoryKind, CategoryName, GroupId, MemberId, UserId,
};
use uuid::Uuid;

use super::{InMemoryGroupRepository, State};
use crate::ports::{CategoryRepository, RepositoryError, WriteError};

/// The built-in category `groceries`.
pub const GROCERIES: CategoryId =
    CategoryId::from_uuid(Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0001));
/// The built-in category `other`.
pub const OTHER: CategoryId =
    CategoryId::from_uuid(Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_000c));

/// Like the database, the creator is kept as a user and shows as their
/// member in the group when read, also after they left.
pub(super) struct StoredCategory {
    group: GroupId,
    id: CategoryId,
    name: CategoryName,
    icon: Option<CategoryIcon>,
    created_by: UserId,
    version: i64,
    deleted: bool,
}

fn built_in() -> Vec<Category> {
    [(GROCERIES, "groceries"), (OTHER, "other")]
        .into_iter()
        .map(|(id, key)| Category {
            id,
            kind: CategoryKind::BuiltIn {
                key: key.to_owned(),
            },
            created_by: None,
            version: 1,
        })
        .collect()
}

fn is_built_in(id: CategoryId) -> bool {
    id == GROCERIES || id == OTHER
}

impl State {
    /// The group's member of `user`, including removed ones.
    pub(super) fn member_id_of(&self, group: GroupId, user: UserId) -> Option<MemberId> {
        self.groups
            .iter()
            .find(|stored| stored.group.id == group)?
            .members
            .iter()
            .find(|(member, _)| member.user == Some(user))
            .map(|(member, _)| member.id)
    }

    /// Whether expenses of the group may use the category: a built-in
    /// one, or one of the group's own that is not deleted.
    pub(super) fn category_available(&self, group: GroupId, id: CategoryId) -> bool {
        (is_built_in(id) && !self.deleted_built_in.contains(&(group, id)))
            || self
                .categories
                .iter()
                .any(|stored| stored.group == group && stored.id == id && !stored.deleted)
    }

    fn category(&self, stored: &StoredCategory) -> Category {
        Category {
            id: stored.id,
            kind: CategoryKind::Custom {
                name: stored.name.clone(),
                icon: stored.icon.clone(),
            },
            created_by: self.member_id_of(stored.group, stored.created_by),
            version: stored.version,
        }
    }

    /// Fails with [`WriteError::CategoryNameTaken`] if another category
    /// of the group has the name, ignoring case.
    fn ensure_free(
        &self,
        group: GroupId,
        name: &CategoryName,
        except: Option<CategoryId>,
    ) -> Result<(), WriteError> {
        let wanted = name.as_str().to_lowercase();
        let taken = self.categories.iter().any(|stored| {
            stored.group == group
                && !stored.deleted
                && Some(stored.id) != except
                && stored.name.as_str().to_lowercase() == wanted
        });
        if taken {
            Err(WriteError::CategoryNameTaken)
        } else {
            Ok(())
        }
    }

    /// Where the group's own category with this version is stored, if
    /// the group exists.
    fn own_category(
        &mut self,
        group: GroupId,
        id: CategoryId,
        version: i64,
    ) -> Result<usize, WriteError> {
        self.group(group)?;
        let index = self
            .categories
            .iter()
            .position(|stored| stored.group == group && stored.id == id && !stored.deleted)
            .ok_or(WriteError::NotFound)?;
        if self.categories[index].version != version {
            return Err(WriteError::VersionConflict);
        }
        Ok(index)
    }
}

#[async_trait]
impl CategoryRepository for InMemoryGroupRepository {
    async fn list(&self, group: GroupId) -> Result<Vec<Category>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let mut own: Vec<&StoredCategory> = state
            .categories
            .iter()
            .filter(|stored| stored.group == group && !stored.deleted)
            .collect();
        own.sort_by_key(|stored| (stored.name.as_str().to_lowercase(), stored.id));
        let own = own.into_iter().map(|stored| state.category(stored));
        Ok(built_in()
            .into_iter()
            .filter(|category| state.category_available(group, category.id))
            .chain(own)
            .collect())
    }

    async fn find(
        &self,
        group: GroupId,
        id: CategoryId,
    ) -> Result<Option<Category>, RepositoryError> {
        Ok(self
            .list(group)
            .await?
            .into_iter()
            .find(|category| category.id == id))
    }

    async fn add(
        &self,
        group: GroupId,
        id: Option<CategoryId>,
        name: &CategoryName,
        icon: Option<&CategoryIcon>,
        by: UserId,
    ) -> Result<Category, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.group(group)?;
        // The database checks the primary key before the names.
        if id.is_some_and(|id| {
            state.categories.iter().any(|stored| stored.id == id) || is_built_in(id)
        }) {
            return Err(WriteError::IdTaken);
        }
        state.ensure_free(group, name, None)?;
        let stored = StoredCategory {
            group,
            id: id.unwrap_or_else(|| CategoryId::from_uuid(state.next_id())),
            name: name.clone(),
            icon: icon.cloned(),
            created_by: by,
            version: 1,
            deleted: false,
        };
        let category = state.category(&stored);
        state.categories.push(stored);
        Ok(category)
    }

    async fn rename(
        &self,
        group: GroupId,
        id: CategoryId,
        version: i64,
        name: &CategoryName,
        icon: Option<&CategoryIcon>,
        _by: UserId,
    ) -> Result<Category, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state.own_category(group, id, version)?;
        state.ensure_free(group, name, Some(id))?;
        let stored = &mut state.categories[index];
        stored.name = name.clone();
        if let Some(icon) = icon {
            stored.icon = Some(icon.clone());
        }
        stored.version += 1;
        Ok(state.category(&state.categories[index]))
    }

    async fn delete(
        &self,
        group: GroupId,
        id: CategoryId,
        version: i64,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state.own_category(group, id, version)?;
        let stored = &mut state.categories[index];
        stored.deleted = true;
        stored.version += 1;
        state.clear_category(group, id);
        Ok(())
    }

    async fn find_built_in(&self, id: CategoryId) -> Result<Option<Category>, RepositoryError> {
        self.check()?;
        Ok(built_in().into_iter().find(|category| category.id == id))
    }

    async fn delete_built_in(
        &self,
        group: GroupId,
        id: CategoryId,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.group(group)?;
        if state.category_available(group, id) {
            state.deleted_built_in.push((group, id));
        }
        state.clear_category(group, id);
        Ok(())
    }

    async fn restore_built_in(
        &self,
        group: GroupId,
        id: CategoryId,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.group(group)?;
        state
            .deleted_built_in
            .retain(|deleted| *deleted != (group, id));
        Ok(())
    }
}
