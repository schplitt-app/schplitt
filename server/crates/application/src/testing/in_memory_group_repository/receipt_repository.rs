//! The receipts of [`InMemoryGroupRepository`].

use std::time::SystemTime;

use async_trait::async_trait;
use chrono::TimeDelta;
use domain::{ExpenseId, GroupId, Receipt, ReceiptId, UserId};

use super::{InMemoryGroupRepository, State};
use crate::ports::{NewReceipt, ReceiptRepository, RepositoryError, StoredReceipt, WriteError};

/// Like the database, the uploader is kept as a user and shows as their
/// member in the group when read.
pub(super) struct StoredReceiptRow {
    group: GroupId,
    expense: ExpenseId,
    new: NewReceipt,
    created_by: UserId,
    version: i64,
    deleted: bool,
    purged: bool,
    created_at: SystemTime,
}

impl State {
    /// How many receipts of the expense are not deleted.
    pub(super) fn receipt_count(&self, group: GroupId, expense: ExpenseId) -> usize {
        self.receipts
            .iter()
            .filter(|row| row.group == group && row.expense == expense && !row.deleted)
            .count()
    }

    fn receipt(&self, row: &StoredReceiptRow) -> Receipt {
        Receipt {
            id: row.new.id,
            expense: row.expense,
            kind: row.new.kind,
            size: row.new.size,
            hash: row.new.hash,
            created_by: self.member_id_of(row.group, row.created_by),
            version: row.version,
        }
    }

    fn group_live(&self, group: GroupId) -> bool {
        self.groups
            .iter()
            .any(|stored| stored.group.id == group && !stored.deleted)
    }

    /// Whether the receipt counts: neither it, its expense nor its group
    /// is deleted.
    fn receipt_live(&self, row: &StoredReceiptRow) -> bool {
        !row.deleted && self.group_live(row.group) && self.expense_live(row.group, row.expense)
    }

    /// The group's receipts of expenses that are not deleted: those that
    /// are not deleted, and the IDs of those that are, ordered by ID.
    pub(super) fn receipt_changes(&self, group: GroupId) -> (Vec<Receipt>, Vec<ReceiptId>) {
        let mut of_group: Vec<&StoredReceiptRow> = self
            .receipts
            .iter()
            .filter(|row| row.group == group && self.expense_live(group, row.expense))
            .collect();
        of_group.sort_by_key(|row| row.new.id);
        let (deleted, live): (Vec<_>, Vec<_>) = of_group.into_iter().partition(|row| row.deleted);
        (
            live.into_iter().map(|row| self.receipt(row)).collect(),
            deleted.into_iter().map(|row| row.new.id).collect(),
        )
    }
}

#[async_trait]
impl ReceiptRepository for InMemoryGroupRepository {
    async fn list(
        &self,
        group: GroupId,
        expense: ExpenseId,
    ) -> Result<Vec<Receipt>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .receipts
            .iter()
            .filter(|row| row.group == group && row.expense == expense && state.receipt_live(row))
            .map(|row| state.receipt(row))
            .collect())
    }

    async fn find(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
    ) -> Result<Option<StoredReceipt>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .receipts
            .iter()
            .find(|row| {
                row.group == group
                    && row.expense == expense
                    && row.new.id == id
                    && state.receipt_live(row)
            })
            .map(|row| StoredReceipt {
                receipt: state.receipt(row),
                storage_key: row.new.storage_key.clone(),
            }))
    }

    async fn add(
        &self,
        group: GroupId,
        expense: ExpenseId,
        receipt: &NewReceipt,
        by: UserId,
    ) -> Result<Receipt, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        if !state.group_live(group) || !state.expense_live(group, expense) {
            return Err(WriteError::NotFound);
        }
        if state.receipts.iter().any(|row| row.new.id == receipt.id) {
            return Err(WriteError::IdTaken);
        }
        let count = state
            .receipts
            .iter()
            .filter(|row| row.group == group && row.expense == expense && !row.deleted)
            .count();
        if count >= Receipt::MAX_PER_EXPENSE {
            return Err(WriteError::TooManyReceipts);
        }
        let row = StoredReceiptRow {
            group,
            expense,
            new: receipt.clone(),
            created_by: by,
            version: 1,
            deleted: false,
            purged: false,
            created_at: SystemTime::now(),
        };
        let added = state.receipt(&row);
        state.receipts.push(row);
        Ok(added)
    }

    async fn upload_wait(
        &self,
        user: UserId,
        interval: TimeDelta,
        limit: usize,
    ) -> Result<Option<TimeDelta>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let now = SystemTime::now();
        let interval = interval.to_std().unwrap_or_default();
        let mut ages: Vec<_> = state
            .receipts
            .iter()
            .filter(|row| row.created_by == user)
            .map(|row| now.duration_since(row.created_at).unwrap_or_default())
            .filter(|age| *age < interval)
            .collect();
        ages.sort();
        Ok(ages
            .get(limit.wrapping_sub(1))
            .filter(|_| limit > 0)
            .map(|oldest| {
                TimeDelta::from_std(interval.saturating_sub(*oldest)).unwrap_or_default()
            }))
    }

    async fn delete(
        &self,
        group: GroupId,
        expense: ExpenseId,
        id: ReceiptId,
        version: i64,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state
            .receipts
            .iter()
            .position(|row| {
                row.group == group
                    && row.expense == expense
                    && row.new.id == id
                    && state.receipt_live(row)
            })
            .ok_or(WriteError::NotFound)?;
        let row = &mut state.receipts[index];
        if row.version != version {
            return Err(WriteError::VersionConflict);
        }
        row.deleted = true;
        row.version += 1;
        Ok(())
    }

    async fn to_purge(
        &self,
        after: Option<ReceiptId>,
        limit: usize,
    ) -> Result<Vec<(ReceiptId, String)>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let mut found: Vec<(ReceiptId, String)> = state
            .receipts
            .iter()
            .filter(|row| !row.purged && !state.receipt_live(row))
            .filter(|row| after.is_none_or(|after| row.new.id > after))
            .map(|row| (row.new.id, row.new.storage_key.clone()))
            .collect();
        found.sort();
        found.truncate(limit);
        Ok(found)
    }

    async fn purged(&self, id: ReceiptId) -> Result<(), RepositoryError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        if let Some(row) = state.receipts.iter_mut().find(|row| row.new.id == id) {
            row.purged = true;
        }
        Ok(())
    }

    async fn known_keys(&self, keys: &[String]) -> Result<Vec<String>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(keys
            .iter()
            .filter(|key| {
                state
                    .receipts
                    .iter()
                    .any(|row| !row.purged && row.new.storage_key == **key)
            })
            .cloned()
            .collect())
    }
}
