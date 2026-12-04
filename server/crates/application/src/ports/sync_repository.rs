//! Port: what changed in a group since a client last pulled it
//! (ADR 0007).

use async_trait::async_trait;
use domain::{
    Category, Expense, ExpenseId, GroupId, Member, Payment, PaymentId, Receipt, ReceiptId,
};

use crate::ports::{GroupWithMembers, RepositoryError};

/// Where a pull ended; the next pull starts there. Clients treat it as
/// opaque.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct SyncCursor(u64);

impl SyncCursor {
    #[must_use]
    pub const fn new(value: u64) -> Self {
        Self(value)
    }

    #[must_use]
    pub const fn value(self) -> u64 {
        self.0
    }
}

/// A group as it is now, with the expenses and payments that changed,
/// all read at the same moment.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupChanges {
    pub group: GroupWithMembers,
    /// See [`super::GroupRepository::removed_members`].
    pub removed_members: Vec<Member>,
    /// The built-in categories, then the group's own by name.
    pub categories: Vec<Category>,
    /// Expenses and payments that changed and are not deleted, ordered
    /// by ID.
    pub expenses: Vec<Expense>,
    pub payments: Vec<Payment>,
    /// Receipts of expenses that are not deleted, as expenses and
    /// payments.
    pub receipts: Vec<Receipt>,
    /// Expenses, payments and receipts that changed and are deleted,
    /// ordered by ID. Receipts of deleted expenses go with them.
    pub deleted_expenses: Vec<ExpenseId>,
    pub deleted_payments: Vec<PaymentId>,
    pub deleted_receipts: Vec<ReceiptId>,
    /// Where the next pull starts.
    pub cursor: SyncCursor,
    /// Whether these are every expense and payment that is not deleted,
    /// so the client replaces what it stored; then nothing is named as
    /// deleted.
    pub complete: bool,
}

#[async_trait]
pub trait SyncRepository: Send + Sync {
    /// The group with the expenses and payments that changed since
    /// `since`. It may also name some that changed before, but never misses
    /// one. Without `since`, or if `since` is not from the storage's
    /// current history (say, after restoring a backup), every one that is
    /// not deleted. `None` if the group does not exist or was deleted.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn changes(
        &self,
        group: GroupId,
        since: Option<SyncCursor>,
    ) -> Result<Option<GroupChanges>, RepositoryError>;
}
