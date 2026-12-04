//! [`SyncRepository`] over [`InMemoryGroupRepository`]. It keeps no log:
//! every pull names all expenses and payments, and with a cursor also all
//! deleted ones. The port allows that, as clients apply a pull
//! idempotently; which changes the database names is tested there.

use async_trait::async_trait;
use domain::GroupId;

use super::InMemoryGroupRepository;
use crate::ports::{
    CategoryRepository, GroupChanges, GroupRepository, RepositoryError, SyncCursor, SyncRepository,
};

/// The cursor every pull ends at.
pub const CURSOR: SyncCursor = SyncCursor::new(1);

#[async_trait]
impl SyncRepository for InMemoryGroupRepository {
    async fn changes(
        &self,
        group: GroupId,
        since: Option<SyncCursor>,
    ) -> Result<Option<GroupChanges>, RepositoryError> {
        let Some(found) = GroupRepository::find(self, group).await? else {
            return Ok(None);
        };
        let removed_members = self.removed_members(group).await?;
        let categories = CategoryRepository::list(self, group).await?;
        self.check()?;
        let state = self.state.lock().unwrap();
        let (expenses, deleted_expenses) = state.expense_changes(group);
        let (payments, deleted_payments) = state.payment_changes(group);
        let (receipts, deleted_receipts) = state.receipt_changes(group);
        let complete = since.is_none();
        Ok(Some(GroupChanges {
            group: found,
            removed_members,
            categories,
            expenses,
            payments,
            receipts,
            deleted_expenses: unless(complete, deleted_expenses),
            deleted_payments: unless(complete, deleted_payments),
            deleted_receipts: unless(complete, deleted_receipts),
            cursor: CURSOR,
            complete,
        }))
    }
}

/// No deleted IDs in a complete pull.
fn unless<T>(complete: bool, deleted: Vec<T>) -> Vec<T> {
    if complete { Vec::new() } else { deleted }
}
