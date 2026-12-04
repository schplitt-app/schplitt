//! Use case: rename a placeholder or change a member's role.

use std::sync::Arc;

use domain::{GroupId, Member, MemberId, Name, Role, UserId};

use crate::policies::GroupAccess;
use crate::ports::GroupRepository;
use crate::use_cases::GroupError;
use crate::use_cases::group_error::{ensure, ensure_version};

/// The changes; fields left `None` stay as they are.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemberUpdate {
    /// The version the change is based on.
    pub version: i64,
    /// Only for placeholders.
    pub display_name: Option<Name>,
    pub role: Option<Role>,
}

pub struct UpdateMember {
    groups: Arc<dyn GroupRepository>,
}

impl UpdateMember {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`],
    /// [`GroupError::VersionConflict`], [`GroupError::NotAPlaceholder`]
    /// when renaming a user, [`GroupError::PlaceholderCannotOwn`],
    /// [`GroupError::LastOwner`], [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        member: MemberId,
        update: MemberUpdate,
    ) -> Result<Member, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let target = current.member(member).ok_or(GroupError::NotFound)?;

        // Who may do what first, then whether the client saw the current
        // state, then the rules that depend on that state.
        let renames = update.display_name.is_some();
        let changes_role = update.role.is_some_and(|role| role != target.role);
        ensure(!renames || access.can_rename_placeholders())?;
        ensure(!changes_role || access.can_change_roles())?;
        ensure_version(target.version, update.version)?;

        let mut changed = target.clone();
        if let Some(name) = update.display_name {
            if !target.is_placeholder() {
                return Err(GroupError::NotAPlaceholder);
            }
            changed.display_name = name.into_string();
        }
        if let Some(role) = update.role.filter(|_| changes_role) {
            if target.is_placeholder() {
                return Err(GroupError::PlaceholderCannotOwn);
            }
            if target.is_owner() && current.owner_count() == 1 {
                return Err(GroupError::LastOwner);
            }
            changed.role = role;
        }
        if changed == *target {
            return Ok(changed);
        }
        Ok(self.groups.update_member(group, &changed, user).await?)
    }
}

#[cfg(test)]
mod tests;
