//! The expenses and payments of [`InMemoryGroupRepository`] in one list.

use std::cmp::Reverse;

use async_trait::async_trait;
use domain::{Entry, EntryFilter, GroupId};
use uuid::Uuid;

use super::InMemoryGroupRepository;
use crate::ports::{EntryPage, EntryRepository, Page, PageCursor, RepositoryError};

#[async_trait]
impl EntryRepository for InMemoryGroupRepository {
    async fn list(
        &self,
        group: GroupId,
        filter: &EntryFilter,
        after: Option<PageCursor<Uuid>>,
        limit: usize,
    ) -> Result<EntryPage, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let expenses = state
            .expense_changes(group)
            .0
            .into_iter()
            .map(Entry::Expense);
        let payments = state
            .payment_changes(group)
            .0
            .into_iter()
            .map(Entry::Payment);
        let mut entries: Vec<Entry> = expenses
            .chain(payments)
            .filter(|entry| filter.matches(entry))
            .filter(|entry| {
                after.is_none_or(|after| (entry.date(), entry.id()) < (after.date, after.id))
            })
            .collect();
        entries.sort_by_key(|entry| Reverse((entry.date(), entry.id())));
        Ok(Page::of_fetched(entries, limit, |entry| {
            PageCursor::from(entry)
        }))
    }
}
