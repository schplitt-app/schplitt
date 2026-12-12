//! The expenses of [`InMemoryGroupRepository`].

use async_trait::async_trait;
use domain::{
    CategoryId, Expense, ExpenseAmounts, ExpenseDetails, ExpenseId, GroupId, MemberId, Statistics,
    StatisticsFilter, UserId,
};

use super::{InMemoryGroupRepository, State};
use crate::ports::{
    ExpensePage, ExpenseRepository, Page, PageCursor, RepositoryError, StatisticsRepository,
    WriteError,
};

/// Like the database, the creator is kept as a user and shows as their
/// member in the group when read.
pub(super) struct StoredExpense {
    group: GroupId,
    id: ExpenseId,
    details: ExpenseDetails,
    amounts: ExpenseAmounts,
    created_by: UserId,
    version: i64,
    deleted: bool,
}

impl State {
    fn expense(&self, stored: &StoredExpense) -> Expense {
        Expense {
            id: stored.id,
            details: stored.details.clone(),
            amounts: stored.amounts.clone(),
            created_by: self.member_id_of(stored.group, stored.created_by),
            version: stored.version,
            receipts: self.receipt_count(stored.group, stored.id),
        }
    }

    fn live_expenses(&self, group: GroupId) -> impl Iterator<Item = &StoredExpense> {
        self.expenses
            .iter()
            .filter(move |stored| stored.group == group && !stored.deleted)
    }

    /// The group's expenses that are not deleted, and the IDs of those
    /// that are, ordered by ID.
    pub(super) fn expense_changes(&self, group: GroupId) -> (Vec<Expense>, Vec<ExpenseId>) {
        let mut of_group: Vec<&StoredExpense> = self
            .expenses
            .iter()
            .filter(|stored| stored.group == group)
            .collect();
        of_group.sort_by_key(|stored| stored.id);
        let (deleted, live): (Vec<_>, Vec<_>) =
            of_group.into_iter().partition(|stored| stored.deleted);
        (
            live.into_iter()
                .map(|stored| self.expense(stored))
                .collect(),
            deleted.into_iter().map(|stored| stored.id).collect(),
        )
    }

    /// Whether the expense exists in the group and is not deleted.
    pub(super) fn expense_live(&self, group: GroupId, id: ExpenseId) -> bool {
        self.live_expenses(group).any(|stored| stored.id == id)
    }

    pub(super) fn has_expenses(&self, group: GroupId) -> bool {
        self.live_expenses(group).next().is_some()
    }

    /// Whether the member pays or shares in an expense that is not
    /// deleted.
    pub(super) fn involved(&self, group: GroupId, member: MemberId) -> bool {
        self.live_expenses(group)
            .any(|stored| stored.details.members().contains(&member))
    }

    /// How every expense that is not deleted moves the balances, in the
    /// base currency: plus what each payer paid, minus each share.
    pub(super) fn expense_movements(
        &self,
        group: GroupId,
    ) -> impl Iterator<Item = (MemberId, i64)> + '_ {
        self.live_expenses(group).flat_map(|stored| {
            let paid = stored
                .amounts
                .payers
                .iter()
                .map(|payer| (payer.member, payer.base_amount.minor()));
            let owed = stored
                .amounts
                .shares
                .iter()
                .map(|share| (share.member, -share.base_amount.minor()));
            paid.chain(owed)
        })
    }

    /// The payers and participants of each live expense of the group.
    pub(super) fn expense_members(
        &self,
        group: GroupId,
    ) -> impl Iterator<Item = Vec<MemberId>> + '_ {
        self.live_expenses(group).map(|stored| {
            let amounts = &stored.amounts;
            (amounts.payers.iter().map(|payer| payer.member))
                .chain(amounts.shares.iter().map(|share| share.member))
                .collect()
        })
    }

    /// Removes a deleted category from the group's expenses, which get a
    /// new version.
    pub(super) fn clear_category(&mut self, group: GroupId, category: CategoryId) {
        for stored in &mut self.expenses {
            if stored.group == group && stored.details.category == Some(category) {
                stored.details.category = None;
                stored.version += 1;
            }
        }
    }

    /// Checks what the database checks before it stores an expense:
    /// members must be current unless `kept` already had them.
    fn check_expense(
        &mut self,
        group: GroupId,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        kept: &[MemberId],
    ) -> Result<(), WriteError> {
        let stored = self.group(group)?;
        if !details
            .members()
            .iter()
            .all(|member| stored.is_current(*member) || kept.contains(member))
        {
            return Err(WriteError::MemberRemoved);
        }
        if stored.group.base_currency != amounts.base_amount.currency() {
            return Err(WriteError::BaseCurrencyChanged);
        }
        if let Some(category) = details.category
            && !self.category_available(group, category)
        {
            return Err(WriteError::CategoryUnavailable);
        }
        Ok(())
    }

    /// Where the expense with this version is stored, if the group exists.
    fn live_expense(
        &mut self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
    ) -> Result<usize, WriteError> {
        self.group(group)?;
        let index = self
            .expenses
            .iter()
            .position(|stored| stored.group == group && stored.id == id && !stored.deleted)
            .ok_or(WriteError::NotFound)?;
        if self.expenses[index].version != version {
            return Err(WriteError::VersionConflict);
        }
        Ok(index)
    }
}

#[async_trait]
impl ExpenseRepository for InMemoryGroupRepository {
    async fn list(
        &self,
        group: GroupId,
        after: Option<PageCursor<ExpenseId>>,
        limit: usize,
    ) -> Result<ExpensePage, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let mut expenses: Vec<Expense> = state
            .live_expenses(group)
            .map(|stored| state.expense(stored))
            .collect();
        let key = |expense: &Expense| std::cmp::Reverse((expense.details.spent_on, expense.id));
        expenses.sort_by_key(key);
        if let Some(after) = after {
            expenses
                .retain(|expense| (expense.details.spent_on, expense.id) < (after.date, after.id));
        }
        Ok(Page::of_fetched(expenses, limit, |expense| {
            PageCursor::from(expense)
        }))
    }

    async fn find(
        &self,
        group: GroupId,
        id: ExpenseId,
    ) -> Result<Option<Expense>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .live_expenses(group)
            .find(|stored| stored.id == id)
            .map(|stored| state.expense(stored)))
    }

    async fn add(
        &self,
        group: GroupId,
        id: Option<ExpenseId>,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        by: UserId,
    ) -> Result<Expense, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.check_expense(group, details, amounts, &[])?;
        if id.is_some_and(|id| state.expenses.iter().any(|stored| stored.id == id)) {
            return Err(WriteError::IdTaken);
        }
        let stored = StoredExpense {
            group,
            id: id.unwrap_or_else(|| ExpenseId::from_uuid(state.next_id())),
            details: details.clone(),
            amounts: amounts.clone(),
            created_by: by,
            version: 1,
            deleted: false,
        };
        let expense = state.expense(&stored);
        state.expenses.push(stored);
        self.note_agent();
        Ok(expense)
    }

    async fn update(
        &self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        _by: UserId,
    ) -> Result<Expense, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state.live_expense(group, id, version)?;
        let kept = state.expenses[index].details.members();
        state.check_expense(group, details, amounts, &kept)?;
        let stored = &mut state.expenses[index];
        stored.details = details.clone();
        stored.amounts = amounts.clone();
        stored.version += 1;
        self.note_agent();
        Ok(state.expense(&state.expenses[index]))
    }

    async fn delete(
        &self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state.live_expense(group, id, version)?;
        let stored = &mut state.expenses[index];
        stored.deleted = true;
        stored.version += 1;
        Ok(())
    }
}

#[async_trait]
impl StatisticsRepository for InMemoryGroupRepository {
    async fn statistics(
        &self,
        group: GroupId,
        filter: &StatisticsFilter,
    ) -> Result<Option<Statistics>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let Some(current) = state.group_with_members(group) else {
            return Ok(None);
        };
        let counted: Vec<&StoredExpense> = state
            .live_expenses(group)
            .filter(|stored| {
                filter.period.contains(stored.details.spent_on)
                    && filter.category.matches(stored.details.category)
            })
            .collect();
        let counts = |member: MemberId| filter.member.is_none_or(|only| only == member);
        let shares = || {
            counted.iter().flat_map(|stored| {
                stored
                    .amounts
                    .shares
                    .iter()
                    .filter(|share| counts(share.member))
                    .map(|share| (*stored, share.member, share.base_amount.minor()))
            })
        };
        let spending = shares()
            .map(|(stored, _, amount)| (stored.details.spent_on, stored.details.category, amount));
        let paid = counted.iter().flat_map(|stored| {
            stored
                .amounts
                .payers
                .iter()
                .filter(|payer| counts(payer.member))
                .map(|payer| (payer.member, payer.base_amount.minor(), 0))
        });
        let members = paid.chain(shares().map(|(_, member, amount)| (member, 0, amount)));
        Statistics::from_sums(current.group.base_currency, spending, members)
            .map(Some)
            .map_err(|error| RepositoryError(Box::new(error)))
    }
}
