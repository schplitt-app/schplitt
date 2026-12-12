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
    /// What members may do; its `ai_agents_allowed` is ignored, see
    /// `ai_agents_allowed`.
    pub permissions: Option<GroupPermissions>,
    /// Whether AI agents may see the group (ADR 0012). On its own, so
    /// clients that don't know it yet keep it when they change the
    /// permissions.
    pub ai_agents_allowed: Option<bool>,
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
            permissions: GroupPermissions {
                ai_agents_allowed: update
                    .ai_agents_allowed
                    .unwrap_or(current.group.permissions.ai_agents_allowed),
                ..update.permissions.unwrap_or(current.group.permissions)
            },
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
