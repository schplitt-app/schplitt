//! Use case: record an expense. Every member may, also for expenses
//! others paid (ADR 0005).

use std::sync::Arc;

use domain::{Expense, ExpenseAmounts, ExpenseDetails, ExpenseId, GroupId, MemberId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{ExpenseRepository, GroupRepository, GroupWithMembers, ReferenceRateRepository};
use crate::use_cases::GroupError;
use crate::use_cases::get_exchange_rate::rate_to_store;

pub struct AddExpense {
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    rates: Arc<dyn ReferenceRateRepository>,
}

impl AddExpense {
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

    /// Without an entered rate, an expense in a foreign currency gets the
    /// ECB's rate of the day it was spent, if the server has one. `id` is
    /// one a client chose, else the expense gets a new one.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::UnknownCategory`] if the category is
    /// deleted or belongs to another group, [`GroupError::IdTaken`], else
    /// see [`checked_amounts`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: Option<ExpenseId>,
        details: &ExpenseDetails,
    ) -> Result<Expense, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let mut details = details.clone();
        details.rate = rate_to_store(
            self.rates.as_ref(),
            details.rate,
            details.amount.currency(),
            details.spent_on,
            current.group.base_currency,
            None,
        )
        .await?;
        let amounts = checked_amounts(&current, &details, &[])?;
        Ok(self
            .expenses
            .add(group, id, &details, &amounts, user)
            .await?)
    }
}

/// Checks the expense against the group and computes its amounts in the
/// base currency. Payers and participants must be current members, or in
/// `kept`: the members an edited expense already had. The repository
/// checks the members again while it writes, and the category.
///
/// # Errors
///
/// [`GroupError::UnknownMember`], [`GroupError::InvalidEntry`].
pub(crate) fn checked_amounts(
    group: &GroupWithMembers,
    details: &ExpenseDetails,
    kept: &[MemberId],
) -> Result<ExpenseAmounts, GroupError> {
    let known = |member: &MemberId| group.member(*member).is_some() || kept.contains(member);
    if !details.members().iter().all(known) {
        return Err(GroupError::UnknownMember);
    }
    Ok(details.amounts(group.group.base_currency)?)
}

#[cfg(test)]
mod tests;
