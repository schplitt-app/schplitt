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

/// Where one kind of object goes on in a complete pull that comes in
/// pages.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum PageMark<Id> {
    /// Nothing of the kind came yet.
    #[default]
    Start,
    /// The ones after this ID, by ID, come next.
    After(Id),
    /// All of the kind came.
    Done,
}

/// One page of a complete pull: up to `limit` expenses, as many payments
/// and as many receipts, each after its mark.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PullPage {
    pub limit: usize,
    pub expenses: PageMark<ExpenseId>,
    pub payments: PageMark<PaymentId>,
    pub receipts: PageMark<ReceiptId>,
}

impl PullPage {
    /// The first page.
    #[must_use]
    pub fn first(limit: usize) -> Self {
        Self {
            limit,
            expenses: PageMark::Start,
            payments: PageMark::Start,
            receipts: PageMark::Start,
        }
    }

    /// Where a kind goes on after this page brought `got` of it, the
    /// page asking from `asked` on: done if it was done already, or if the
    /// page had room for more.
    #[must_use]
    pub fn mark_after<Id: Copy>(&self, asked: PageMark<Id>, got: &[Id]) -> PageMark<Id> {
        match (asked, got.last()) {
            (PageMark::Done, _) => PageMark::Done,
            (_, Some(last)) if got.len() >= self.limit => PageMark::After(*last),
            _ => PageMark::Done,
        }
    }

    /// The next page after one that brought these; `None` if every kind
    /// is done.
    #[must_use]
    pub fn next(
        &self,
        expenses: PageMark<ExpenseId>,
        payments: PageMark<PaymentId>,
        receipts: PageMark<ReceiptId>,
    ) -> Option<Self> {
        let done = matches!(
            (expenses, payments, receipts),
            (PageMark::Done, PageMark::Done, PageMark::Done)
        );
        (!done).then_some(Self {
            limit: self.limit,
            expenses,
            payments,
            receipts,
        })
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
    /// deleted. A complete pull in pages has them only with all its pages.
    pub complete: bool,
    /// The page that follows, if the pull came in pages and this was not
    /// the last.
    pub next_page: Option<PullPage>,
}

#[async_trait]
pub trait SyncRepository: Send + Sync {
    /// The group with the expenses and payments that changed since
    /// `since`. It may also name some that changed before, but never misses
    /// one. Without `since`, or if `since` is not from the storage's
    /// current history (say, after restoring a backup), every one that is
    /// not deleted; with `page`, only that page of them. An incremental
    /// pull ignores `page` and comes whole. `None` if the group does not
    /// exist or was deleted.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn changes(
        &self,
        group: GroupId,
        since: Option<SyncCursor>,
        page: Option<PullPage>,
    ) -> Result<Option<GroupChanges>, RepositoryError>;
}
