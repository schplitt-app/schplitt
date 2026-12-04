//! Port: the expenses of a group (ADR 0005).

use async_trait::async_trait;
use domain::{Expense, ExpenseAmounts, ExpenseDetails, ExpenseId, GroupId, UserId};

use crate::ports::{Page, PageCursor, RepositoryError, WriteError};

/// A page of expenses.
pub type ExpensePage = Page<Expense, ExpenseId>;

impl From<&Expense> for PageCursor<ExpenseId> {
    fn from(expense: &Expense) -> Self {
        Self {
            date: expense.details.spent_on,
            id: expense.id,
        }
    }
}

/// Reads only see expenses that are not deleted. Writes fail with
/// [`WriteError::NotFound`] once the group is deleted; those that take a
/// version apply only if the stored version is still that one, and
/// increase it. Shares are replaced together with their expense.
#[async_trait]
pub trait ExpenseRepository: Send + Sync {
    /// Up to `limit` expenses, newest first, starting after `after`.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(
        &self,
        group: GroupId,
        after: Option<PageCursor<ExpenseId>>,
        limit: usize,
    ) -> Result<ExpensePage, RepositoryError>;

    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, group: GroupId, id: ExpenseId)
    -> Result<Option<Expense>, RepositoryError>;

    /// Stores a new expense, with the `id` a client chose or a new one.
    /// `amounts` are in the base currency the group has when the expense
    /// is stored; a base currency change waits for this or makes this fail.
    ///
    /// # Errors
    ///
    /// [`WriteError::MemberRemoved`] if a payer or a participant is no
    /// longer a member, [`WriteError::BaseCurrencyChanged`] if the group's
    /// base currency is not the one of `amounts`,
    /// [`WriteError::CategoryUnavailable`] if the category is deleted or
    /// belongs to another group, [`WriteError::IdTaken`], else see
    /// [`WriteError`].
    async fn add(
        &self,
        group: GroupId,
        id: Option<ExpenseId>,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        by: UserId,
    ) -> Result<Expense, WriteError>;

    /// Replaces the expense with its shares. It may keep members who
    /// were removed, but not add them.
    ///
    /// # Errors
    ///
    /// As for [`ExpenseRepository::add`].
    async fn update(
        &self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        by: UserId,
    ) -> Result<Expense, WriteError>;

    /// Marks the expense as deleted.
    ///
    /// # Errors
    ///
    /// See [`WriteError`].
    async fn delete(
        &self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError>;
}
