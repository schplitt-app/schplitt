//! Use case: add a placeholder member for someone without an account.

use std::sync::Arc;

use domain::{GroupId, Member, MemberId, Name, UserId};

use crate::policies::GroupAccess;
use crate::ports::GroupRepository;
use crate::use_cases::GroupError;
use crate::use_cases::group_error::ensure;

pub struct AddPlaceholder {
    groups: Arc<dyn GroupRepository>,
}

impl AddPlaceholder {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>) -> Self {
        Self { groups }
    }

    /// `id` is one a client chose, else the placeholder gets a new one.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`], [`GroupError::Forbidden`] if the user may
    /// not manage members, [`GroupError::GroupFull`],
    /// [`GroupError::IdTaken`], [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: Option<MemberId>,
        name: &Name,
    ) -> Result<Member, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        ensure(access.can_add_placeholders())?;
        // Checked before the write, like the access: two placeholders added
        // at the same moment can pass the limit by one.
        if current.is_full() {
            return Err(GroupError::GroupFull);
        }
        Ok(self.groups.add_placeholder(group, id, name, user).await?)
    }
}

#[cfg(test)]
mod tests;
