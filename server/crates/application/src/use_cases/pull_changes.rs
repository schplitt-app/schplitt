//! Use case: what changed in a group since a client last pulled it, for
//! one of its members (ADR 0007).

use std::sync::Arc;

use domain::{GroupId, MemberId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupChanges, GroupRepository, PullPage, SyncCursor, SyncRepository};
use crate::use_cases::GroupError;

/// The changes, and the member who asked.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PulledChanges {
    pub changes: GroupChanges,
    pub me: MemberId,
}

pub struct PullChanges {
    groups: Arc<dyn GroupRepository>,
    sync: Arc<dyn SyncRepository>,
}

impl PullChanges {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, sync: Arc<dyn SyncRepository>) -> Self {
        Self { groups, sync }
    }

    /// Without `since`, every expense and payment that is not deleted,
    /// or with `page` one page of them.
    /// Membership is checked before the pull, so others cause no work,
    /// and again on the state that is pulled.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, so a client knows to drop it;
    /// [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        since: Option<SyncCursor>,
        page: Option<PullPage>,
    ) -> Result<PulledChanges, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let changes = self
            .sync
            .changes(group, since, page)
            .await?
            .ok_or(GroupError::NotFound)?;
        let me = GroupAccess::of(user, &changes.group)
            .ok_or(GroupError::NotFound)?
            .me()
            .id;
        Ok(PulledChanges { changes, me })
    }
}

#[cfg(test)]
mod tests;
