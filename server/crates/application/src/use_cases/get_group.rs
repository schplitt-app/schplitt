//! Use case: a group with its members, for one of its members.

use std::sync::Arc;

use domain::{Group, GroupId, Member, MemberId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, GroupWithMembers};
use crate::use_cases::GroupError;

/// A group as one of its members sees it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupDetails {
    pub group: Group,
    pub members: Vec<Member>,
    /// See [`GroupRepository::removed_members`].
    pub removed_members: Vec<Member>,
    /// The member who asked.
    pub me: MemberId,
}

impl GroupDetails {
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the user is not a member.
    pub(crate) fn for_user(
        user: UserId,
        group: GroupWithMembers,
        removed_members: Vec<Member>,
    ) -> Result<Self, GroupError> {
        let me = GroupAccess::of(user, &group)
            .ok_or(GroupError::NotFound)?
            .me()
            .id;
        Ok(Self {
            group: group.group,
            members: group.members,
            removed_members,
            me,
        })
    }
}

pub struct GetGroup {
    groups: Arc<dyn GroupRepository>,
}

impl GetGroup {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member; [`GroupError::Storage`] if it cannot be loaded.
    pub async fn execute(&self, user: UserId, id: GroupId) -> Result<GroupDetails, GroupError> {
        let group = self.groups.find(id).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &group).ok_or(GroupError::NotFound)?;
        let removed = self.groups.removed_members(id).await?;
        GroupDetails::for_user(user, group, removed)
    }
}

#[cfg(test)]
mod tests;
