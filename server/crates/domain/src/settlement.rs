//! Net balances of a group and the transfers that settle them (ADR 0003).

use std::cmp::Reverse;
use std::collections::{BTreeMap, BinaryHeap};

use crate::currency::Currency;
use crate::member::MemberId;
use crate::money::{Money, MoneyError};
use crate::split::{Share, SplitError, validate_shares};

/// Net balance per member in the group's base currency. Positive means the
/// group owes the member money, negative means the member owes the group.
/// All balances always add up to zero.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Balances {
    currency: Currency,
    net: BTreeMap<MemberId, i64>,
}

/// One payment that settles (part of) the balances.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Transfer {
    pub from: MemberId,
    pub to: MemberId,
    pub amount: Money,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum BalanceError {
    #[error(transparent)]
    Money(#[from] MoneyError),
    #[error(transparent)]
    Shares(#[from] SplitError),
    #[error("a payment needs a positive amount")]
    NonPositivePayment,
    #[error("a member cannot pay themselves")]
    SelfPayment,
    #[error("the payers paid {paid} but the shares come to {owed}")]
    PaidNotOwed { paid: i128, owed: i128 },
    #[error("the balances add up to {0} instead of zero")]
    Unbalanced(i128),
}

impl Balances {
    #[must_use]
    pub fn new(currency: Currency) -> Self {
        Self {
            currency,
            net: BTreeMap::new(),
        }
    }

    /// Balances that were added up elsewhere, e.g. by the database. A
    /// member listed more than once gets the sum; members with a balance
    /// of zero are left out.
    ///
    /// # Errors
    ///
    /// [`BalanceError::Unbalanced`] unless they add up to zero,
    /// [`BalanceError::Money`] if a sum does not fit into `i64`.
    pub fn from_net(
        currency: Currency,
        net: impl IntoIterator<Item = (MemberId, i64)>,
    ) -> Result<Self, BalanceError> {
        let mut deltas: BTreeMap<MemberId, i128> = BTreeMap::new();
        for (member, balance) in net {
            *deltas.entry(member).or_default() += i128::from(balance);
        }
        let sum: i128 = deltas.values().sum();
        if sum != 0 {
            return Err(BalanceError::Unbalanced(sum));
        }
        let mut balances = Self::new(currency);
        balances.apply(&deltas)?;
        balances.net.retain(|_, balance| *balance != 0);
        Ok(balances)
    }

    #[must_use]
    pub const fn currency(&self) -> Currency {
        self.currency
    }

    /// Records an expense: every payer advanced what they paid and every
    /// participant owes their share. Both must be in the balance currency
    /// and add up to the same total; convert foreign ones with
    /// [`ExchangeRate::convert_shares`](crate::ExchangeRate::convert_shares).
    ///
    /// # Errors
    ///
    /// [`BalanceError::Shares`] unless there is at least one payer and one
    /// share, each member once per list and none negative;
    /// [`BalanceError::PaidNotOwed`] unless both add up to the same total;
    /// [`BalanceError::Money`] on a currency mismatch or overflow. The
    /// balances stay unchanged in every error case.
    pub fn record_expense(&mut self, paid: &[Share], owed: &[Share]) -> Result<(), BalanceError> {
        let paid = self.minors(paid)?;
        let owed = self.minors(owed)?;
        let total = |values: &[(MemberId, i64)]| -> i128 {
            values.iter().map(|&(_, minor)| i128::from(minor)).sum()
        };
        if total(&paid) != total(&owed) {
            return Err(BalanceError::PaidNotOwed {
                paid: total(&paid),
                owed: total(&owed),
            });
        }

        let mut deltas = BTreeMap::new();
        for &(member, minor) in &paid {
            *deltas.entry(member).or_default() += i128::from(minor);
        }
        for &(member, minor) in &owed {
            *deltas.entry(member).or_default() -= i128::from(minor);
        }
        self.apply(&deltas)
    }

    /// The shares as minor units, checked.
    fn minors(&self, shares: &[Share]) -> Result<Vec<(MemberId, i64)>, BalanceError> {
        for share in shares {
            share.amount.ensure_currency(self.currency)?;
        }
        let values: Vec<(MemberId, i64)> = shares
            .iter()
            .map(|share| (share.member, share.amount.minor()))
            .collect();
        validate_shares(&values)?;
        Ok(values)
    }

    /// Records a payment from one member to another, e.g. a settled transfer.
    ///
    /// # Errors
    ///
    /// [`BalanceError::NonPositivePayment`], [`BalanceError::SelfPayment`],
    /// or [`BalanceError::Money`] on a currency mismatch or overflow; the
    /// balances stay unchanged in every error case.
    pub fn record_payment(
        &mut self,
        from: MemberId,
        to: MemberId,
        amount: Money,
    ) -> Result<(), BalanceError> {
        if from == to {
            return Err(BalanceError::SelfPayment);
        }
        if !amount.is_positive() {
            return Err(BalanceError::NonPositivePayment);
        }
        amount.ensure_currency(self.currency)?;
        let minor = i128::from(amount.minor());
        self.apply(&BTreeMap::from([(from, minor), (to, -minor)]))
    }

    /// The balance of one member; zero for members without any entries.
    #[must_use]
    pub fn of(&self, member: MemberId) -> Money {
        Money::new(self.net.get(&member).copied().unwrap_or(0), self.currency)
    }

    /// All members with an entry, ordered by member ID.
    pub fn iter(&self) -> impl Iterator<Item = (MemberId, Money)> + '_ {
        self.net
            .iter()
            .map(|(&member, &minor)| (member, Money::new(minor, self.currency)))
    }

    /// Transfers that bring every balance to zero.
    ///
    /// Greedy: the largest debtor pays the largest creditor until one of them
    /// is settled, ties going to the lower member ID. This needs at most
    /// n − 1 transfers for n members with a non-zero balance.
    #[must_use]
    pub fn transfers(&self) -> Vec<Transfer> {
        greedy_transfers(&self.net)
            .into_iter()
            .map(|(from, to, minor)| Transfer {
                from,
                to,
                amount: Money::new(minor, self.currency),
            })
            .collect()
    }

    /// Adds the net change per member, all or nothing: every new balance is
    /// computed first and written only if all of them fit into `i64`.
    fn apply(&mut self, deltas: &BTreeMap<MemberId, i128>) -> Result<(), BalanceError> {
        let updated = deltas
            .iter()
            .map(|(&member, &delta)| {
                let current = i128::from(self.net.get(&member).copied().unwrap_or(0));
                i64::try_from(current + delta)
                    .map(|balance| (member, balance))
                    .map_err(|_| MoneyError::Overflow)
            })
            .collect::<Result<Vec<_>, _>>()?;
        self.net.extend(updated);
        Ok(())
    }
}

fn greedy_transfers(net: &BTreeMap<MemberId, i64>) -> Vec<(MemberId, MemberId, i64)> {
    // Max-heaps by amount; `Reverse` makes the lower member ID win ties.
    let mut creditors = BinaryHeap::new();
    let mut debtors = BinaryHeap::new();
    for (&member, &balance) in net {
        match balance.signum() {
            1 => creditors.push((balance.unsigned_abs(), Reverse(member))),
            -1 => debtors.push((balance.unsigned_abs(), Reverse(member))),
            _ => {}
        }
    }

    let mut transfers = Vec::new();
    while let (Some((credit, Reverse(creditor))), Some((debt, Reverse(debtor)))) =
        (creditors.pop(), debtors.pop())
    {
        let amount = credit.min(debt);
        if credit > amount {
            creditors.push((credit - amount, Reverse(creditor)));
        }
        if debt > amount {
            debtors.push((debt - amount, Reverse(debtor)));
        }
        let amount = i64::try_from(amount).expect("bounded by a positive i64 credit");
        transfers.push((debtor, creditor, amount));
    }
    transfers
}

#[cfg(test)]
mod tests;
