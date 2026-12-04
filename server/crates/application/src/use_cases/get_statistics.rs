//! Use case: where a group's money went (ADR 0006).

use std::sync::Arc;

use domain::{GroupId, Statistics, StatisticsFilter, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, StatisticsRepository};
use crate::use_cases::GroupError;

pub struct GetStatistics {
    groups: Arc<dyn GroupRepository>,
    statistics: Arc<dyn StatisticsRepository>,
}

impl GetStatistics {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        statistics: Arc<dyn StatisticsRepository>,
    ) -> Self {
        Self { groups, statistics }
    }

    /// Sums of the group's expenses in its base currency, for every
    /// member to see. A member or category the group does not know
    /// counts nothing.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        filter: &StatisticsFilter,
    ) -> Result<Statistics, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        self.statistics
            .statistics(group, filter)
            .await?
            .ok_or(GroupError::NotFound)
    }
}

#[cfg(test)]
mod tests;
