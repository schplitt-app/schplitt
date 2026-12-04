//! Use case: an owner deletes the group. It disappears for all members;
//! the rows stay, marked as deleted, so offline clients learn about it
//! (ADR 0007).

use std::sync::Arc;

use domain::{GroupId, UserId};

use crate::policies::GroupAccess;
use crate::ports::GroupRepository;
use crate::use_cases::GroupError;
use crate::use_cases::group_error::{ensure, ensure_version};

pub struct DeleteGroup {
    groups: Arc<dyn GroupRepository>,
}

impl DeleteGroup {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`] for members who
    /// are not owners, [`GroupError::VersionConflict`],
    /// [`GroupError::Storage`].
    pub async fn execute(&self, user: UserId, id: GroupId, version: i64) -> Result<(), GroupError> {
        let current = self.groups.find(id).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        ensure(access.can_change_settings())?;
        ensure_version(current.group.version, version)?;
        Ok(self.groups.delete(id, version, user).await?)
    }
}

#[cfg(test)]
mod tests;
