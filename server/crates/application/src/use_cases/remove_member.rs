//! Use case: remove a member from a group, or leave it. The member's
//! expenses and payments stay.

use std::sync::Arc;

use domain::{GroupId, MemberId, UserId};

use crate::policies::GroupAccess;
use crate::ports::GroupRepository;
use crate::use_cases::GroupError;
use crate::use_cases::group_error::{ensure, ensure_version};

pub struct RemoveMember {
    groups: Arc<dyn GroupRepository>,
}

impl RemoveMember {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`],
    /// [`GroupError::VersionConflict`], [`GroupError::LastOwner`] when the
    /// last owner would leave, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        member: MemberId,
        version: i64,
    ) -> Result<(), GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let target = current.member(member).ok_or(GroupError::NotFound)?;
        ensure(access.can_remove(target))?;
        ensure_version(target.version, version)?;
        if target.is_owner() && current.owner_count() == 1 {
            return Err(GroupError::LastOwner);
        }
        Ok(self
            .groups
            .remove_member(group, member, version, user)
            .await?)
    }
}

#[cfg(test)]
mod tests;
