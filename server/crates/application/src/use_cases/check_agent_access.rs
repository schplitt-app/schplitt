//! Use case: whether a user's AI agent may do something in a group
//! (ADR 0012): the lower of the user's and the group's limit, and never
//! more than the user may themselves.

use std::sync::Arc;

use domain::{AgentAccess, ExpenseId, GroupId, PaymentId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{AgentRepository, ExpenseRepository, GroupRepository, PaymentRepository};
use crate::use_cases::GroupError;

/// What the agent wants to do.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentNeed {
    Read,
    Add,
    ChangeExpense(ExpenseId),
    ChangePayment(PaymentId),
}

impl AgentNeed {
    #[must_use]
    pub const fn writes(self) -> bool {
        !matches!(self, Self::Read)
    }
}

/// The answer.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentVerdict {
    Allowed,
    /// The agent sees the group but may not do this; with the level that
    /// counts, so it can tell the user why.
    Refused(AgentAccess),
}

pub struct CheckAgentAccess {
    agents: Arc<dyn AgentRepository>,
    groups: Arc<dyn GroupRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    payments: Arc<dyn PaymentRepository>,
}

impl CheckAgentAccess {
    #[must_use]
    pub fn new(
        agents: Arc<dyn AgentRepository>,
        groups: Arc<dyn GroupRepository>,
        expenses: Arc<dyn ExpenseRepository>,
        payments: Arc<dyn PaymentRepository>,
    ) -> Self {
        Self {
            agents,
            groups,
            expenses,
            payments,
        }
    }

    /// The level that counts for the user's agents in the group.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the user is not a member, or the group
    /// is closed to their agents: they must not learn it exists.
    /// [`GroupError::Storage`].
    pub async fn level(&self, user: UserId, group: GroupId) -> Result<AgentAccess, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let level = access.agent_access(self.agents.access(user).await?);
        if level.may_read() {
            Ok(level)
        } else {
            Err(GroupError::NotFound)
        }
    }

    /// Whether the agent may do `need`. An entry that does not exist is
    /// allowed here, so the use case that does it answers as usual.
    ///
    /// # Errors
    ///
    /// As [`Self::level`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        need: AgentNeed,
    ) -> Result<AgentVerdict, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let level = access.agent_access(self.agents.access(user).await?);
        if !level.may_read() {
            return Err(GroupError::NotFound);
        }
        let allowed = match need {
            AgentNeed::Read => true,
            AgentNeed::Add => level.may_add(),
            AgentNeed::ChangeExpense(id) => match self.expenses.find(group, id).await? {
                Some(expense) => access.agent_may_change_expense(level, &expense),
                None => true,
            },
            AgentNeed::ChangePayment(id) => match self.payments.find(group, id).await? {
                Some(payment) => access.agent_may_change_payment(level, &payment),
                None => true,
            },
        };
        Ok(if allowed {
            AgentVerdict::Allowed
        } else {
            AgentVerdict::Refused(level)
        })
    }
}

#[cfg(test)]
mod tests;
