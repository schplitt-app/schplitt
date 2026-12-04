//! Use case: a group's payments, page by page.

use std::sync::Arc;

use domain::{GroupId, PaymentId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, PageCursor, PageSize, PaymentPage, PaymentRepository};
use crate::use_cases::GroupError;

pub struct ListPayments {
    groups: Arc<dyn GroupRepository>,
    payments: Arc<dyn PaymentRepository>,
}

impl ListPayments {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, payments: Arc<dyn PaymentRepository>) -> Self {
        Self { groups, payments }
    }

    /// Up to `size` payments, newest first, starting after `after`.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        after: Option<PageCursor<PaymentId>>,
        size: PageSize,
    ) -> Result<PaymentPage, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        Ok(self.payments.list(group, after, size.get()).await?)
    }
}

#[cfg(test)]
mod tests;
