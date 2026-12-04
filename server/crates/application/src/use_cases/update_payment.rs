//! Use case: change a payment as a whole.

use std::sync::Arc;

use domain::{GroupId, Payment, PaymentDetails, PaymentId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, GroupWithMembers, PaymentRepository, ReferenceRateRepository};
use crate::use_cases::GroupError;
use crate::use_cases::get_exchange_rate::rate_to_store;
use crate::use_cases::group_error::{ensure, ensure_version};

pub struct UpdatePayment {
    groups: Arc<dyn GroupRepository>,
    payments: Arc<dyn PaymentRepository>,
    rates: Arc<dyn ReferenceRateRepository>,
}

impl UpdatePayment {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        payments: Arc<dyn PaymentRepository>,
        rates: Arc<dyn ReferenceRateRepository>,
    ) -> Self {
        Self {
            groups,
            payments,
            rates,
        }
    }

    /// The rate is treated as for expenses, see
    /// [`UpdateExpense::execute`](crate::use_cases::UpdateExpense::execute).
    ///
    /// # Errors
    ///
    /// See [`payment_to_change`] and [`AddPayment::execute`](crate::use_cases::AddPayment::execute).
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: PaymentId,
        version: i64,
        details: &PaymentDetails,
    ) -> Result<Payment, GroupError> {
        let (current_group, current) =
            payment_to_change(&self.groups, &self.payments, user, group, id, version).await?;
        let mut details = details.clone();
        details.rate = rate_to_store(
            self.rates.as_ref(),
            details.rate,
            details.amount.currency(),
            details.paid_on,
            current_group.group.base_currency,
            current.details.rate.map(|rate| {
                (
                    rate,
                    current.details.amount.currency(),
                    current.details.paid_on,
                )
            }),
        )
        .await?;
        let base_amount = details.base_amount(current_group.group.base_currency)?;
        Ok(self
            .payments
            .update(group, id, version, &details, base_amount, user)
            .await?)
    }
}

/// The payment the user may change, with its group, if the request is
/// based on its current version.
///
/// # Errors
///
/// [`GroupError::NotFound`] if the group or payment does not exist or the
/// user is not a member, [`GroupError::Forbidden`] if the user may not
/// change it, [`GroupError::VersionConflict`], [`GroupError::Storage`].
pub(crate) async fn payment_to_change(
    groups: &Arc<dyn GroupRepository>,
    payments: &Arc<dyn PaymentRepository>,
    user: UserId,
    group: GroupId,
    id: PaymentId,
    version: i64,
) -> Result<(GroupWithMembers, Payment), GroupError> {
    let current = groups.find(group).await?.ok_or(GroupError::NotFound)?;
    let access = GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
    let payment = payments
        .find(group, id)
        .await?
        .ok_or(GroupError::NotFound)?;
    ensure(access.can_change_payment(&payment))?;
    ensure_version(payment.version, version)?;
    Ok((current, payment))
}

#[cfg(test)]
mod tests;
