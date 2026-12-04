//! Port: payments between the members of a group (ADR 0005).

use async_trait::async_trait;
use domain::{GroupId, Money, Payment, PaymentDetails, PaymentId, UserId};

use crate::ports::{Page, PageCursor, RepositoryError, WriteError};

/// A page of payments.
pub type PaymentPage = Page<Payment, PaymentId>;

impl From<&Payment> for PageCursor<PaymentId> {
    fn from(payment: &Payment) -> Self {
        Self {
            date: payment.details.paid_on,
            id: payment.id,
        }
    }
}

/// Reads only see payments that are not deleted. Writes fail with
/// [`WriteError::NotFound`] once the group is deleted; those that take a
/// version apply only if the stored version is still that one, and
/// increase it. Payments may name members who were removed, so a balance
/// they left behind can still be settled.
#[async_trait]
pub trait PaymentRepository: Send + Sync {
    /// Up to `limit` payments, newest first, starting after `after`.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(
        &self,
        group: GroupId,
        after: Option<PageCursor<PaymentId>>,
        limit: usize,
    ) -> Result<PaymentPage, RepositoryError>;

    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, group: GroupId, id: PaymentId)
    -> Result<Option<Payment>, RepositoryError>;

    /// Stores a new payment, with the `id` a client chose or a new one.
    /// `base_amount` is in the base currency the group has when the
    /// payment is stored; a base currency change waits for this or makes
    /// this fail.
    ///
    /// # Errors
    ///
    /// [`WriteError::MemberUnknown`] if sender or receiver was never a
    /// member of the group, [`WriteError::BaseCurrencyChanged`] if the
    /// group's base currency is not the one of `base_amount`,
    /// [`WriteError::IdTaken`], else see [`WriteError`].
    async fn add(
        &self,
        group: GroupId,
        id: Option<PaymentId>,
        details: &PaymentDetails,
        base_amount: Money,
        by: UserId,
    ) -> Result<Payment, WriteError>;

    /// Replaces the payment.
    ///
    /// # Errors
    ///
    /// As for [`PaymentRepository::add`].
    async fn update(
        &self,
        group: GroupId,
        id: PaymentId,
        version: i64,
        details: &PaymentDetails,
        base_amount: Money,
        by: UserId,
    ) -> Result<Payment, WriteError>;

    /// Marks the payment as deleted.
    ///
    /// # Errors
    ///
    /// See [`WriteError`].
    async fn delete(
        &self,
        group: GroupId,
        id: PaymentId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError>;
}
