//! Use case: delete a payment.

use std::sync::Arc;

use domain::{GroupId, PaymentId, UserId};

use crate::ports::{GroupRepository, PaymentRepository};
use crate::use_cases::GroupError;
use crate::use_cases::update_payment::payment_to_change;

pub struct DeletePayment {
    groups: Arc<dyn GroupRepository>,
    payments: Arc<dyn PaymentRepository>,
}

impl DeletePayment {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, payments: Arc<dyn PaymentRepository>) -> Self {
        Self { groups, payments }
    }

    /// # Errors
    ///
    /// See [`payment_to_change`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: PaymentId,
        version: i64,
    ) -> Result<(), GroupError> {
        payment_to_change(&self.groups, &self.payments, user, group, id, version).await?;
        Ok(self.payments.delete(group, id, version, user).await?)
    }
}

#[cfg(test)]
mod tests;
