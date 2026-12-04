//! Use case: record a payment between two members. Every member may,
//! also between others (ADR 0005).

use std::sync::Arc;

use domain::{GroupId, Payment, PaymentDetails, PaymentId, UserId};

use crate::policies::GroupAccess;
use crate::ports::{GroupRepository, PaymentRepository, ReferenceRateRepository};
use crate::use_cases::GroupError;
use crate::use_cases::get_exchange_rate::rate_to_store;

pub struct AddPayment {
    groups: Arc<dyn GroupRepository>,
    payments: Arc<dyn PaymentRepository>,
    rates: Arc<dyn ReferenceRateRepository>,
}

impl AddPayment {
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

    /// Sender and receiver may be members who were removed, so a balance
    /// they left behind can be settled. Without an entered rate, a payment
    /// in a foreign currency gets the ECB's rate of its day, if the server
    /// has one. `id` is one a client chose, else the payment gets a new one.
    ///
    /// # Errors
    ///
    /// [`GroupError::NotFound`] if the group does not exist or the user is
    /// not a member, [`GroupError::InvalidEntry`],
    /// [`GroupError::UnknownMember`] if sender or receiver was never a
    /// member, [`GroupError::BaseCurrencyChanged`], [`GroupError::IdTaken`],
    /// [`GroupError::Storage`].
    pub async fn execute(
        &self,
        user: UserId,
        group: GroupId,
        id: Option<PaymentId>,
        details: &PaymentDetails,
    ) -> Result<Payment, GroupError> {
        let current = self.groups.find(group).await?.ok_or(GroupError::NotFound)?;
        GroupAccess::of(user, &current).ok_or(GroupError::NotFound)?;
        let mut details = details.clone();
        details.rate = rate_to_store(
            self.rates.as_ref(),
            details.rate,
            details.amount.currency(),
            details.paid_on,
            current.group.base_currency,
            None,
        )
        .await?;
        let base_amount = details.base_amount(current.group.base_currency)?;
        Ok(self
            .payments
            .add(group, id, &details, base_amount, user)
            .await?)
    }
}

#[cfg(test)]
mod tests;
