//! Use case: an owner changes the group's name, base currency or
//! permissions.

use std::sync::Arc;

use domain::{Currency, Group, GroupId, GroupPermissions, Name, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, GroupWithMembers};
use crate::use_cases::group_error::{ensure, ensure_version};
use crate::use_cases::{GroupDetails, GroupError};

/// The changes; fields left `None` stay as they are.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupUpdate {
    /// The version the change is based on.
    pub version: i64,
    pub name: Option<Name>,
    pub base_currency: Option<Currency>,
    pub permissions: Option<GroupPermissions>,
}

pub struct UpdateGroup {
    groups: Arc<dyn GroupRepository>,
}

impl UpdateGroup {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`] for members who
    /// are not owners, [`GroupError::VersionConflict`],
    /// [`GroupError::HasEntries`] for a new base currency in a group with
    /// expenses or payments, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        id: GroupId,
        update: GroupUpdate,
    ) -> Result<GroupDetails, GroupError> {
        let current = self.groups.find(id).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        ensure(access.can_change_settings())?;
        ensure_version(current.group.version, update.version)?;

        let changed = Group {
            id,
            name: update.name.unwrap_or_else(|| current.group.name.clone()),
            base_currency: update.base_currency.unwrap_or(current.group.base_currency),
            permissions: update.permissions.unwrap_or(current.group.permissions),
            version: update.version,
        };
        if changed == current.group {
            let removed = self.groups.removed_members(id).await?;
            return GroupDetails::for_user(user, current, removed);
        }
        let group = self.groups.update(&changed, user).await?;
        let removed = self.groups.removed_members(id).await?;
        GroupDetails::for_user(
            user,
            GroupWithMembers {
                group,
                members: current.members,
            },
            removed,
        )
    }
}

#[cfg(test)]
mod tests;
