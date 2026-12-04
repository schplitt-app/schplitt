//! Payments between members, e.g. a transfer that settles a debt. They
//! count against the balances like expenses (ADR 0005) and are stored in
//! the table `settlements`.

use std::fmt;

use chrono::NaiveDate;
use uuid::Uuid;

use crate::currency::Currency;
use crate::entry::{EntryError, Note, RateSnapshot, check_base, conversion, too_large};
use crate::member::MemberId;
use crate::money::Money;

/// Identifies a payment. IDs are UUID version 7.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PaymentId(Uuid);

impl PaymentId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for PaymentId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for PaymentId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// A payment as a member enters it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PaymentDetails {
    /// Who paid; their balance goes up.
    pub from: MemberId,
    /// Who received it; their balance goes down.
    pub to: MemberId,
    /// In the currency it was paid in.
    pub amount: Money,
    /// Required if the amount is not in the group's base currency, and
    /// only then.
    pub rate: Option<RateSnapshot>,
    pub paid_on: NaiveDate,
    pub note: Option<Note>,
}

impl PaymentDetails {
    /// The amount in `base`, converted with the payment's rate.
    ///
    /// # Errors
    ///
    /// [`EntryError::SameMember`] if a member pays themselves,
    /// [`EntryError::InvalidAmount`] if the converted amount rounds to
    /// zero (a payment that settles nothing), else as for
    /// [`ExpenseDetails::amounts`](crate::ExpenseDetails::amounts) without
    /// the split.
    pub fn base_amount(&self, base: Currency) -> Result<Money, EntryError> {
        if self.from == self.to {
            return Err(EntryError::SameMember);
        }
        let converted = match conversion(self.amount, self.rate, base)? {
            None => self.amount,
            Some(rate) => rate.convert(self.amount).map_err(too_large)?,
        };
        if converted.is_zero() {
            return Err(EntryError::InvalidAmount);
        }
        check_base(converted)
    }

    /// Sender and receiver, ordered by ID.
    #[must_use]
    pub fn members(&self) -> [MemberId; 2] {
        let mut members = [self.from, self.to];
        members.sort_unstable();
        members
    }
}

/// A stored payment.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Payment {
    pub id: PaymentId,
    pub details: PaymentDetails,
    /// The amount in the group's base currency, converted once when the
    /// payment was saved.
    pub base_amount: Money,
    /// The member who recorded it, also after they left; `None` once
    /// their account is deleted.
    pub created_by: Option<MemberId>,
    /// See [`Group::version`](crate::Group::version).
    pub version: i64,
}

#[cfg(test)]
mod tests;
