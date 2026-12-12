//! The payments of [`InMemoryGroupRepository`], and the balances from
//! its expenses and payments.

use std::collections::BTreeMap;

use async_trait::async_trait;
use domain::{Balances, GroupId, MemberId, Money, Payment, PaymentDetails, PaymentId, UserId};

use super::{InMemoryGroupRepository, State};
use crate::ports::{
    BalanceRepository, Page, PageCursor, PaymentPage, PaymentRepository, RepositoryError,
    WriteError,
};

/// Like the database, the creator is kept as a user and shows as their
/// member in the group when read.
pub(super) struct StoredPayment {
    group: GroupId,
    id: PaymentId,
    details: PaymentDetails,
    base_amount: Money,
    created_by: UserId,
    version: i64,
    deleted: bool,
}

impl State {
    fn payment(&self, stored: &StoredPayment) -> Payment {
        Payment {
            id: stored.id,
            details: stored.details.clone(),
            base_amount: stored.base_amount,
            created_by: self.member_id_of(stored.group, stored.created_by),
            version: stored.version,
        }
    }

    fn live_payments(&self, group: GroupId) -> impl Iterator<Item = &StoredPayment> {
        self.payments
            .iter()
            .filter(move |stored| stored.group == group && !stored.deleted)
    }

    /// The group's payments that are not deleted, and the IDs of those
    /// that are, ordered by ID.
    pub(super) fn payment_changes(&self, group: GroupId) -> (Vec<Payment>, Vec<PaymentId>) {
        let mut of_group: Vec<&StoredPayment> = self
            .payments
            .iter()
            .filter(|stored| stored.group == group)
            .collect();
        of_group.sort_by_key(|stored| stored.id);
        let (deleted, live): (Vec<_>, Vec<_>) =
            of_group.into_iter().partition(|stored| stored.deleted);
        (
            live.into_iter()
                .map(|stored| self.payment(stored))
                .collect(),
            deleted.into_iter().map(|stored| stored.id).collect(),
        )
    }

    pub(super) fn has_payments(&self, group: GroupId) -> bool {
        self.live_payments(group).next().is_some()
    }

    /// Whether the member sent or received a payment that is not deleted.
    pub(super) fn pays(&self, group: GroupId, member: MemberId) -> bool {
        self.live_payments(group)
            .any(|stored| stored.details.members().contains(&member))
    }

    /// Checks what the database checks before it stores a payment:
    /// sender and receiver were members at some point.
    fn check_payment(
        &mut self,
        group: GroupId,
        details: &PaymentDetails,
        base_amount: Money,
    ) -> Result<(), WriteError> {
        let stored = self.group(group)?;
        let known = |id: MemberId| stored.members.iter().any(|(member, _)| member.id == id);
        if !details.members().into_iter().all(known) {
            return Err(WriteError::MemberUnknown);
        }
        if stored.group.base_currency != base_amount.currency() {
            return Err(WriteError::BaseCurrencyChanged);
        }
        Ok(())
    }

    fn live_payment(
        &mut self,
        group: GroupId,
        id: PaymentId,
        version: i64,
    ) -> Result<usize, WriteError> {
        self.group(group)?;
        let index = self
            .payments
            .iter()
            .position(|stored| stored.group == group && stored.id == id && !stored.deleted)
            .ok_or(WriteError::NotFound)?;
        if self.payments[index].version != version {
            return Err(WriteError::VersionConflict);
        }
        Ok(index)
    }
}

#[async_trait]
impl PaymentRepository for InMemoryGroupRepository {
    async fn list(
        &self,
        group: GroupId,
        after: Option<PageCursor<PaymentId>>,
        limit: usize,
    ) -> Result<PaymentPage, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let mut payments: Vec<Payment> = state
            .live_payments(group)
            .map(|stored| state.payment(stored))
            .collect();
        payments.sort_by_key(|payment| std::cmp::Reverse((payment.details.paid_on, payment.id)));
        if let Some(after) = after {
            payments
                .retain(|payment| (payment.details.paid_on, payment.id) < (after.date, after.id));
        }
        Ok(Page::of_fetched(payments, limit, |payment| {
            PageCursor::from(payment)
        }))
    }

    async fn find(
        &self,
        group: GroupId,
        id: PaymentId,
    ) -> Result<Option<Payment>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .live_payments(group)
            .find(|stored| stored.id == id)
            .map(|stored| state.payment(stored)))
    }

    async fn add(
        &self,
        group: GroupId,
        id: Option<PaymentId>,
        details: &PaymentDetails,
        base_amount: Money,
        by: UserId,
    ) -> Result<Payment, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.check_payment(group, details, base_amount)?;
        if id.is_some_and(|id| state.payments.iter().any(|stored| stored.id == id)) {
            return Err(WriteError::IdTaken);
        }
        let stored = StoredPayment {
            group,
            id: id.unwrap_or_else(|| PaymentId::from_uuid(state.next_id())),
            details: details.clone(),
            base_amount,
            created_by: by,
            version: 1,
            deleted: false,
        };
        let payment = state.payment(&stored);
        state.payments.push(stored);
        self.note_agent();
        Ok(payment)
    }

    async fn update(
        &self,
        group: GroupId,
        id: PaymentId,
        version: i64,
        details: &PaymentDetails,
        base_amount: Money,
        _by: UserId,
    ) -> Result<Payment, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state.live_payment(group, id, version)?;
        state.check_payment(group, details, base_amount)?;
        let stored = &mut state.payments[index];
        stored.details = details.clone();
        stored.base_amount = base_amount;
        stored.version += 1;
        self.note_agent();
        Ok(state.payment(&state.payments[index]))
    }

    async fn delete(
        &self,
        group: GroupId,
        id: PaymentId,
        version: i64,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let index = state.live_payment(group, id, version)?;
        let stored = &mut state.payments[index];
        stored.deleted = true;
        stored.version += 1;
        Ok(())
    }
}

impl State {
    /// The member's net balance in the group's base currency.
    pub(super) fn net_balance(&self, group: GroupId, member: MemberId) -> i64 {
        let expenses: i64 = self
            .expense_movements(group)
            .filter(|(moved, _)| *moved == member)
            .map(|(_, movement)| movement)
            .sum();
        let payments: i64 = self
            .live_payments(group)
            .map(|stored| {
                let minor = stored.base_amount.minor();
                if stored.details.from == member {
                    minor
                } else if stored.details.to == member {
                    -minor
                } else {
                    0
                }
            })
            .sum();
        expenses + payments
    }
}

#[async_trait]
impl BalanceRepository for InMemoryGroupRepository {
    async fn balances(&self, group: GroupId) -> Result<Option<Balances>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let Some(current) = state.group_with_members(group) else {
            return Ok(None);
        };
        let mut net: BTreeMap<MemberId, i64> = BTreeMap::new();
        for (member, movement) in state.expense_movements(group) {
            *net.entry(member).or_default() += movement;
        }
        for stored in state.live_payments(group) {
            let minor = stored.base_amount.minor();
            *net.entry(stored.details.from).or_default() += minor;
            *net.entry(stored.details.to).or_default() -= minor;
        }
        let mut pairs = Vec::new();
        for present in state.expense_members(group) {
            for &a in &present {
                pairs.extend(present.iter().map(|&b| (a, b)));
            }
        }
        for stored in state.live_payments(group) {
            pairs.push((stored.details.from, stored.details.to));
        }
        Balances::from_net(current.group.base_currency, net)
            .map(|balances| Some(balances.with_acquaintances(pairs)))
            .map_err(|error| RepositoryError(Box::new(error)))
    }
}
