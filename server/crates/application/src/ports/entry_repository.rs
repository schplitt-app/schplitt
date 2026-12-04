//! Port: a group's expenses and payments in one list (ADR 0006).

use async_trait::async_trait;
use domain::{Entry, EntryFilter, GroupId};
use uuid::Uuid;

use crate::ports::{Page, PageCursor, RepositoryError};

/// A page of expenses and payments. Cursors name an expense's or a
/// payment's ID; the IDs of both come from one space.
pub type EntryPage = Page<Entry, Uuid>;

impl From<&Entry> for PageCursor<Uuid> {
    fn from(entry: &Entry) -> Self {
        Self {
            date: entry.date(),
            id: entry.id(),
        }
    }
}

/// Reads only see entries that are not deleted.
#[async_trait]
pub trait EntryRepository: Send + Sync {
    /// Up to `limit` entries that match `filter`, newest first by date
    /// and then by ID, starting after `after`.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(
        &self,
        group: GroupId,
        filter: &EntryFilter,
        after: Option<PageCursor<Uuid>>,
        limit: usize,
    ) -> Result<EntryPage, RepositoryError>;
}
