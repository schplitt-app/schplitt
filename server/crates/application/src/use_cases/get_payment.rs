//! Use case: one payment of a group.

use std::sync::Arc;

use domain::{GroupId, Payment, PaymentId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, PaymentRepository};
use crate::use_cases::GroupError;

pub struct GetPayment {
    groups: Arc<dyn GroupRepository>,
    payments: Arc<dyn PaymentRepository>,
}

impl GetPayment {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, payments: Arc<dyn PaymentRepository>) -> Self {
        Self { groups, payments }
    }

    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group or payment does not exist or
    /// the user is not a member, [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: PaymentId,
    ) -> Result<Payment, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        self.payments
            .find(group, id)
            .await?
            .ok_or(GroupError::NotFound)
    }
}

#[cfg(test)]
mod tests;
