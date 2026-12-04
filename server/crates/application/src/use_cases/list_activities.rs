//! Use case: a group's activity log, page by page (ADR 0006).

use std::sync::Arc;

use domain::{GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{ActivityPage, ActivityRepository, GroupRepository, PageSize};
use crate::use_cases::GroupError;

pub struct ListActivities {
    groups: Arc<dyn GroupRepository>,
    activities: Arc<dyn ActivityRepository>,
}

impl ListActivities {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, activities: Arc<dyn ActivityRepository>) -> Self {
        Self { groups, activities }
    }

    /// Up to `size` activities, newest first, before the activity
    /// `before`. Every member may read the whole log (ADR 0004).
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        before: Option<i64>,
        size: PageSize,
    ) -> Result<ActivityPage, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.activities.list(group, before, size.get()).await?)
    }
}

#[cfg(test)]
mod tests;
