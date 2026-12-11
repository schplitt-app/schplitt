//! Use case: where a user wants to be paid back (ADR 0011), for the user
//! themselves and for their co-members.

use std::sync::Arc;

use domain::{GroupId, MemberId, PayeeDetails, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, PayeeRepository, RepositoryError};
use crate::use_cases::GroupError;

pub struct GetPayeeDetails {
    groups: Arc<dyn GroupRepository>,
    payees: Arc<dyn PayeeRepository>,
}

impl GetPayeeDetails {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, payees: Arc<dyn PayeeRepository>) -> Self {
        Self { groups, payees }
    }

    /// What `user`, the signed-in user, saved; empty if nothing.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn own(&self, user: UserId) -> Result<PayeeDetails, RepositoryError> {
        self.payees.find(user).await
    }

    /// What the account behind `member` saved, for `user`, a current
    /// member of `group`. Only current members with an account share
    /// them: one who left shares nothing any more.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group or member does not exist, the
    /// user or the member is not a current member, the member is a
    /// placeholder or saved nothing: all the same, so nobody learns more
    /// than they may. [`GroupError::Storage`] if the storage fails.
    pub async fn of_member(
        &self,
        user: UserId,
        group: GroupId,
        member: MemberId,
    ) -> Result<PayeeDetails, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let account = current
            .member(member)
            .and_then(|target| target.user)
            .ok_or(GroupError::NotFound)?;
        let details = self.payees.find(account).await?;
        if details.is_empty() {
            return Err(GroupError::NotFound);
        }
        Ok(details)
    }
}

#[cfg(test)]
mod tests;
