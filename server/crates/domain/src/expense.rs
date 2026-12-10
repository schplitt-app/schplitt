//! Expenses: who paid how much for what, and how it is split among the
//! members of a group (ADR 0003, ADR 0005).

use std::collections::BTreeSet;
use std::fmt;

use chrono::NaiveDate;
use uuid::Uuid;

use crate::category::CategoryId;
use crate::currency::Currency;
use crate::entry::{EntryError, Note, RateSnapshot, check_base, conversion, too_large};
use crate::exchange_rate::ExchangeError;
use crate::member::MemberId;
use crate::money::Money;
use crate::name::{Name, NameError};
use crate::split::{Share, Split};

/// Longest title the database accepts, in characters.
pub const MAX_TITLE_CHARS: usize = 200;

/// Identifies an expense. IDs are UUID version 7.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ExpenseId(Uuid);

impl ExpenseId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for ExpenseId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for ExpenseId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// What an expense was for: a [`Name`] of at most [`MAX_TITLE_CHARS`]
/// characters.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct ExpenseTitle(Name);

impl ExpenseTitle {
    /// Trims the input and checks it like [`Name::parse`].
    ///
    /// # Errors
    ///
    /// [`NameError`] if nothing is left, the title is too long or it
    /// contains characters that are not shown.
    pub fn parse(input: &str) -> Result<Self, NameError> {
        Name::parse_at_most(input, MAX_TITLE_CHARS).map(Self)
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        self.0.as_str()
    }
}

impl fmt::Display for ExpenseTitle {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// Who paid an expense and how much, in minor units of its currency
/// (ADR 0005): at least one member, each once with a positive amount,
/// ordered by member. That the amounts add up to the expense's amount is
/// checked by [`ExpenseDetails::amounts`].
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Payers(Vec<(MemberId, i64)>);

/// Why a list of payers is not valid.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum PayersError {
    #[error("an expense needs at least one payer")]
    NoPayers,
    #[error("member {0} pays more than once")]
    DuplicateMember(MemberId),
    #[error("member {0} needs a positive amount")]
    NonPositiveAmount(MemberId),
    #[error("the payers' amounts add up to {actual} instead of {expected} minor units")]
    Sum { expected: i64, actual: i128 },
}

impl Payers {
    /// Checks the payers and orders them by member.
    ///
    /// # Errors
    ///
    /// [`PayersError::NoPayers`], [`PayersError::DuplicateMember`] or
    /// [`PayersError::NonPositiveAmount`].
    pub fn new(payers: impl IntoIterator<Item = (MemberId, i64)>) -> Result<Self, PayersError> {
        let mut payers: Vec<(MemberId, i64)> = payers.into_iter().collect();
        if payers.is_empty() {
            return Err(PayersError::NoPayers);
        }
        let mut seen = BTreeSet::new();
        for &(member, amount) in &payers {
            if !seen.insert(member) {
                return Err(PayersError::DuplicateMember(member));
            }
            if amount <= 0 {
                return Err(PayersError::NonPositiveAmount(member));
            }
        }
        payers.sort_unstable_by_key(|&(member, _)| member);
        Ok(Self(payers))
    }

    /// One member who paid `amount`, all of the expense.
    ///
    /// # Errors
    ///
    /// [`PayersError::NonPositiveAmount`].
    pub fn one(member: MemberId, amount: Money) -> Result<Self, PayersError> {
        Self::new([(member, amount.minor())])
    }

    /// Each payer with their amount in minor units, ordered by member.
    #[must_use]
    pub fn amounts(&self) -> &[(MemberId, i64)] {
        &self.0
    }

    /// The payers, ordered by ID.
    pub fn members(&self) -> impl Iterator<Item = MemberId> + '_ {
        self.0.iter().map(|&(member, _)| member)
    }

    #[must_use]
    pub fn contains(&self, member: MemberId) -> bool {
        self.members().any(|payer| payer == member)
    }

    /// The payers as shares of `total`.
    fn paid(&self, total: Money) -> Result<Vec<Share>, PayersError> {
        let actual: i128 = self.0.iter().map(|&(_, amount)| i128::from(amount)).sum();
        if actual != i128::from(total.minor()) {
            return Err(PayersError::Sum {
                expected: total.minor(),
                actual,
            });
        }
        Ok(self
            .0
            .iter()
            .map(|&(member, amount)| Share {
                member,
                amount: Money::new(amount, total.currency()),
            })
            .collect())
    }
}

/// An expense as a member enters it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExpenseDetails {
    pub title: ExpenseTitle,
    pub category: Option<CategoryId>,
    pub spent_on: NaiveDate,
    /// What was paid, in the currency it was paid in.
    pub amount: Money,
    /// Required if the amount is not in the group's base currency, and
    /// only then.
    pub rate: Option<RateSnapshot>,
    pub payers: Payers,
    pub split: Split,
    pub note: Option<Note>,
}

/// The part of an expense one member owes or paid, as entered and in the
/// base currency.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ExpenseShare {
    pub member: MemberId,
    pub amount: Money,
    pub base_amount: Money,
}

/// What an expense comes to: its total in the base currency, what every
/// payer paid and every participant's share, both ordered by member.
/// Computed once when the expense is saved and kept, so later rate
/// changes never change it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExpenseAmounts {
    pub base_amount: Money,
    pub payers: Vec<ExpenseShare>,
    pub shares: Vec<ExpenseShare>,
}

impl ExpenseDetails {
    /// Splits the amount, converts it into `base` and checks the limits.
    ///
    /// # Errors
    ///
    /// [`EntryError::InvalidAmount`] unless the amount is positive and,
    /// also converted, at most [`MAX_AMOUNT`](crate::entry::MAX_AMOUNT) (the converted amount may
    /// round to zero); [`EntryError::RateRequired`] and
    /// [`EntryError::RateNotAllowed`] for a missing or needless rate;
    /// [`EntryError::InvalidRate`] for a rate out of range;
    /// [`EntryError::InvalidSplit`] if the split does not fit the amount,
    /// [`EntryError::InvalidPayers`] if the payers do not add up to it.
    pub fn amounts(&self, base: Currency) -> Result<ExpenseAmounts, EntryError> {
        let rate = conversion(self.amount, self.rate, base)?;
        let paid = self
            .payers
            .paid(self.amount)
            .map_err(EntryError::InvalidPayers)?;
        let shares = self
            .split
            .apply(self.amount)
            .map_err(EntryError::InvalidSplit)?;
        let (base_amount, base_paid, base_shares) = match rate {
            None => (self.amount, paid.clone(), shares.clone()),
            Some(rate) => {
                let base_amount = rate.convert(self.amount).map_err(too_large)?;
                let convert = |shares: &[Share]| {
                    rate.convert_shares(shares).map_err(|error| match error {
                        ExchangeError::Money(error) => too_large(error),
                        other => EntryError::InvalidRate(other),
                    })
                };
                (base_amount, convert(&paid)?, convert(&shares)?)
            }
        };
        let base_amount = check_base(base_amount)?;
        Ok(ExpenseAmounts {
            base_amount,
            payers: in_both(&paid, base_paid),
            shares: in_both(&shares, base_shares),
        })
    }

    /// The payers and everyone with a share, each once, ordered by ID.
    #[must_use]
    pub fn members(&self) -> Vec<MemberId> {
        let mut members: Vec<MemberId> = self.payers.members().collect();
        members.extend(self.split.members());
        members.sort_unstable();
        members.dedup();
        members
    }
}

/// Pairs shares with their converted counterparts, ordered by member.
fn in_both(shares: &[Share], base_shares: Vec<Share>) -> Vec<ExpenseShare> {
    let mut paired: Vec<ExpenseShare> = shares
        .iter()
        .zip(base_shares)
        .map(|(share, base_share)| ExpenseShare {
            member: share.member,
            amount: share.amount,
            base_amount: base_share.amount,
        })
        .collect();
    paired.sort_by_key(|share| share.member);
    paired
}

/// A stored expense.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Expense {
    pub id: ExpenseId,
    pub details: ExpenseDetails,
    pub amounts: ExpenseAmounts,
    /// The member who recorded it, also after they left; `None` once
    /// their account is deleted.
    pub created_by: Option<MemberId>,
    /// See [`Group::version`](crate::Group::version).
    pub version: i64,
    /// How many receipts it has that are not deleted; up to
    /// [`Receipt::MAX_PER_EXPENSE`](crate::Receipt::MAX_PER_EXPENSE).
    pub receipts: usize,
}

#[cfg(test)]
mod tests;
