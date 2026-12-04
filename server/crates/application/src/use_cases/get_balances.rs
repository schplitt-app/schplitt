//! Use case: who owes whom in a group, and the transfers that settle it
//! (ADR 0003, ADR 0005).

use std::sync::Arc;

use domain::{Balances, GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{BalanceRepository, GroupRepository};
use crate::use_cases::GroupError;

pub struct GetBalances {
    groups: Arc<dyn GroupRepository>,
    balances: Arc<dyn BalanceRepository>,
}

impl GetBalances {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, balances: Arc<dyn BalanceRepository>) -> Self {
        Self { groups, balances }
    }

    /// The balances in the group's base currency; removed members keep
    /// theirs until a payment settles it.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`] if the storage fails or its
    /// balances do not add up to zero.
    pub async fn execute(&self, user: UserId, group: GroupId) -> Result<Balances, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        self.balances
            .balances(group)
            .await?
            .ok_or(GroupError::NotFound)
    }
}

#[cfg(test)]
mod tests;
