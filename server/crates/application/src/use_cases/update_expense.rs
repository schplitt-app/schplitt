//! Use case: change an expense as a whole.

use std::sync::Arc;

use domain::{Expense, ExpenseDetails, ExpenseId, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{ExpenseRepository, GroupRepository, GroupWithMembers, ReferenceRateRepository};
use crate::use_cases::GroupError;
use crate::use_cases::add_expense::checked_amounts;
use crate::use_cases::get_exchange_rate::rate_to_store;
use crate::use_cases::group_error::{ensure, ensure_version};

pub struct UpdateExpense {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    rates: Arc<dyn ReferenceRateRepository>,
}

impl UpdateExpense {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        expenses: Arc<dyn ExpenseRepository>,
        rates: Arc<dyn ReferenceRateRepository>,
    ) -> Self {
        Self {
            groups,
            expenses,
            rates,
        }
    }

    /// Members who left may stay in the expense, but nobody who left can
    /// be added to it. A rate that stays the same keeps its source, so an
    /// ECB rate sent back unchanged is not taken for one entered by hand;
    /// for a new day it gets that day's ECB rate instead. Without a rate,
    /// it gets the ECB's as when adding an expense.
    ///
    /// # Errors
    ///
    /// See [`expense_to_change`] and [`checked_amounts`];
    /// [`GroupError::UnknownCategory`] as for adding an expense.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        details: &ExpenseDetails,
    ) -> Result<Expense, GroupError> {
        let (current_group, current) =
            expense_to_change(&self.groups, &self.expenses, user, group, id, version).await?;
        let mut details = details.clone();
        details.rate = rate_to_store(
            self.rates.as_ref(),
            details.rate,
            details.amount.currency(),
            details.spent_on,
            current_group.group.base_currency,
            current.details.rate.map(|rate| {
                (
                    rate,
                    current.details.amount.currency(),
                    current.details.spent_on,
                )
            }),
        )
        .await?;
        let kept = current.details.members();
        let amounts = checked_amounts(&current_group, &details, &kept)?;
        Ok(self
            .expenses
            .update(group, id, version, &details, &amounts, user)
            .await?)
    }
}

/// The expense the user may change, with its group, if the request is
/// based on its current version.
///
/// # Errors
///
/// [`GroupError::NotFound`] if the group or expense does not exist or the
/// user is not a member, [`GroupError::Forbidden`] if the user may not
/// change it, [`GroupError::VersionConflict`], [`GroupError::Storage`].
pub(crate) async fn expense_to_change(
    groups: &Arc<dyn GroupRepository>,
    expenses: &Arc<dyn ExpenseRepository>,
    user: UserId,
    group: GroupId,
    id: ExpenseId,
    version: i64,
) -> Result<(GroupWithMembers, Expense), GroupError> {
    let current = groups.find(group).await?.ok_or(GroupError::NotFound)?;
    let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
    let expense = expenses
        .find(group, id)
        .await?
        .ok_or(GroupError::NotFound)?;
    ensure(access.can_change_expense(&expense))?;
    ensure_version(expense.version, version)?;
    Ok((current, expense))
}

#[cfg(test)]
mod tests;
