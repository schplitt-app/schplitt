//! Use case: a group's expenses and payments together, filtered and page
//! by page (ADR 0006).

use std::sync::Arc;

use domain::{EntryFilter, GroupId, UserId};
use uuid::Uuid;

use crate::policies::GroupAccess;
use crate::ports::{EntryPage, EntryRepository, GroupRepository, PageCursor, PageSize};
use crate::use_cases::GroupError;

pub struct ListEntries {
    groups: Arc<dyn GroupRepository>,
    entries: Arc<dyn EntryRepository>,
}

impl ListEntries {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, entries: Arc<dyn EntryRepository>) -> Self {
        Self { groups, entries }
    }

    /// Up to `size` entries that match `filter`, newest first, starting
    /// after `after`. A member or category the group does not know
    /// matches nothing.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        filter: &EntryFilter,
        after: Option<PageCursor<Uuid>>,
        size: PageSize,
    ) -> Result<EntryPage, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.entries.list(group, filter, after, size.get()).await?)
    }
}

#[cfg(test)]
mod tests;
