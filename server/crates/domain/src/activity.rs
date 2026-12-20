//! The activity log (ADR 0006): who changed what in a group and when, with
//! the state of the object after each change. The state before is the
//! previous snapshot of the same object; comparing the two says which
//! fields changed.

use crate::agent::{ActingAgent, AgentAccess};
use chrono::{DateTime, NaiveDate, Utc};
use uuid::Uuid;

use crate::category::CategoryId;
use crate::member::{MemberId, Role};
use crate::split::SplitMethod;

/// What happened to the object.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum ActivityEvent {
    Created,
    Changed,
    Deleted,
    /// A placeholder was added.
    Added,
    /// A user joined, came back after leaving, or took over a placeholder.
    Joined,
    /// The member left on their own.
    Left,
    /// Someone else removed the member.
    Removed,
    /// The user deleted their account; the member stays as a placeholder
    /// with their name (ADR 0004).
    AccountDeleted,
}

/// The group's settings.
// The group's permission switches as they were; see `GroupPermissions`.
#[allow(clippy::struct_excessive_bools)]
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupSnapshot {
    pub name: String,
    pub base_currency: String,
    pub members_can_invite: bool,
    pub members_can_manage_members: bool,
    pub members_can_edit_all_entries: bool,
    pub ai_access: AgentAccess,
}

/// A member: the placeholder's name or the user's name at the time.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemberSnapshot {
    pub name: String,
    pub role: Role,
    pub placeholder: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CategorySnapshot {
    /// A built-in category the group deleted or restored, by its key.
    /// Restoring it counts as [`ActivityEvent::Created`].
    BuiltIn { key: String },
    /// One of the group's own categories.
    Custom { name: String },
}

/// A member who paid part of an expense, in minor units of its currency.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SnapshotPayer {
    pub member: MemberId,
    pub amount: i64,
}

/// A member's share of an expense: what it came to, in minor units of its
/// currency, and what was entered (`None` for an equal split).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SnapshotShare {
    pub member: MemberId,
    pub amount: i64,
    pub value: Option<i64>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExpenseSnapshot {
    pub title: String,
    pub category: Option<CategoryId>,
    pub spent_on: NaiveDate,
    pub amount: i64,
    pub currency: String,
    /// As stored, e.g. "1.0712".
    pub exchange_rate: Option<String>,
    pub base_amount: i64,
    pub split_method: SplitMethod,
    pub note: Option<String>,
    /// Ordered by member.
    pub payers: Vec<SnapshotPayer>,
    /// Ordered by member.
    pub shares: Vec<SnapshotShare>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PaymentSnapshot {
    pub from: MemberId,
    pub to: MemberId,
    pub amount: i64,
    pub currency: String,
    pub exchange_rate: Option<String>,
    pub base_amount: i64,
    pub paid_on: NaiveDate,
    pub note: Option<String>,
}

/// An object's state after a change.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Snapshot {
    Group(GroupSnapshot),
    Member(MemberSnapshot),
    Category(CategorySnapshot),
    Expense(ExpenseSnapshot),
    Payment(PaymentSnapshot),
}

/// A field a change touched, as clients show it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum ActivityField {
    /// A group's, member's or category's name.
    Name,
    BaseCurrency,
    MembersCanInvite,
    MembersCanManageMembers,
    MembersCanEditAllEntries,
    AiAccess,
    Role,
    Title,
    Category,
    /// When an expense was spent or a payment made.
    Date,
    /// The amount, its currency or the rate.
    Amount,
    /// Who paid, or how much each payer paid.
    Payers,
    /// Who shares in it, how, or what was entered for them.
    Shares,
    Note,
    /// Who sent a payment.
    From,
    /// Who received a payment.
    To,
}

impl Snapshot {
    /// The fields that differ from `before`, in the order clients show
    /// them. Snapshots of different kinds have nothing in common.
    ///
    /// Payers and shares count as changed only where what was entered
    /// changed: a new amount spreads differently over the same people,
    /// which [`ActivityField::Amount`] already says.
    #[must_use]
    pub fn changes_from(&self, before: &Self) -> Vec<ActivityField> {
        use ActivityField as F;
        let mut fields = Vec::new();
        let mut differ = |field, changed: bool| {
            if changed {
                fields.push(field);
            }
        };
        match (before, self) {
            (Self::Group(old), Self::Group(new)) => {
                differ(F::Name, old.name != new.name);
                differ(F::BaseCurrency, old.base_currency != new.base_currency);
                differ(
                    F::MembersCanInvite,
                    old.members_can_invite != new.members_can_invite,
                );
                differ(
                    F::MembersCanManageMembers,
                    old.members_can_manage_members != new.members_can_manage_members,
                );
                differ(
                    F::MembersCanEditAllEntries,
                    old.members_can_edit_all_entries != new.members_can_edit_all_entries,
                );
                differ(F::AiAccess, old.ai_access != new.ai_access);
            }
            (Self::Member(old), Self::Member(new)) => {
                // A user's name comes from their account, which they
                // rename outside the group; only a placeholder's name is
                // changed in it.
                differ(
                    F::Name,
                    old.placeholder && new.placeholder && old.name != new.name,
                );
                differ(F::Role, old.role != new.role);
            }
            (Self::Category(old), Self::Category(new)) => {
                differ(F::Name, old != new);
            }
            (Self::Expense(old), Self::Expense(new)) => {
                differ(F::Title, old.title != new.title);
                differ(F::Category, old.category != new.category);
                differ(F::Date, old.spent_on != new.spent_on);
                differ(
                    F::Amount,
                    (old.amount, &old.currency, &old.exchange_rate)
                        != (new.amount, &new.currency, &new.exchange_rate),
                );
                differ(F::Payers, payers_changed(old, new));
                differ(F::Shares, shares_changed(old, new));
                differ(F::Note, old.note != new.note);
            }
            (Self::Payment(old), Self::Payment(new)) => {
                differ(F::From, old.from != new.from);
                differ(F::To, old.to != new.to);
                differ(
                    F::Amount,
                    (old.amount, &old.currency, &old.exchange_rate)
                        != (new.amount, &new.currency, &new.exchange_rate),
                );
                differ(F::Date, old.paid_on != new.paid_on);
                differ(F::Note, old.note != new.note);
            }
            _ => {}
        }
        fields
    }
}

/// Other payers, or other amounts between several of them; a single
/// payer always pays the whole amount.
fn payers_changed(old: &ExpenseSnapshot, new: &ExpenseSnapshot) -> bool {
    let members = |payers: &[SnapshotPayer]| payers.iter().map(|p| p.member).collect::<Vec<_>>();
    members(&old.payers) != members(&new.payers)
        || (new.payers.len() > 1 && old.payers != new.payers)
}

/// Another split method, other participants, or other values entered.
fn shares_changed(old: &ExpenseSnapshot, new: &ExpenseSnapshot) -> bool {
    let entered = |shares: &[SnapshotShare]| {
        shares
            .iter()
            .map(|s| (s.member, s.value))
            .collect::<Vec<_>>()
    };
    old.split_method != new.split_method || entered(&old.shares) != entered(&new.shares)
}

/// One entry of a group's activity log.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Activity {
    /// Grows with every row; pages of the log follow it.
    pub id: i64,
    pub at: DateTime<Utc>,
    /// The member who acted; `None` if nobody did, e.g. a placeholder
    /// added by a user who has since been deleted.
    pub actor: Option<MemberId>,
    /// The AI app or agent key the actor made the change through, if any.
    pub agent: Option<ActingAgent>,
    pub event: ActivityEvent,
    /// The group, member, category, expense or payment.
    pub object: Uuid,
    /// The state before, if the log has one.
    pub before: Option<Snapshot>,
    pub after: Snapshot,
}

impl Activity {
    /// What the change touched; empty for events that create or delete,
    /// and when the log has no state before.
    #[must_use]
    pub fn changes(&self) -> Vec<ActivityField> {
        match (&self.before, self.event) {
            (Some(before), ActivityEvent::Changed | ActivityEvent::Joined) => {
                self.after.changes_from(before)
            }
            _ => Vec::new(),
        }
    }

    /// The members and categories the activity names, for clients to show
    /// their names: the actor and everyone in the snapshots.
    #[must_use]
    pub fn named(&self) -> (Vec<MemberId>, Vec<CategoryId>) {
        let mut members: Vec<MemberId> = self.actor.into_iter().collect();
        let mut categories = Vec::new();
        for snapshot in self.before.iter().chain([&self.after]) {
            match snapshot {
                Snapshot::Expense(expense) => {
                    members.extend(expense.payers.iter().map(|p| p.member));
                    members.extend(expense.shares.iter().map(|s| s.member));
                    categories.extend(expense.category);
                }
                Snapshot::Payment(payment) => members.extend([payment.from, payment.to]),
                Snapshot::Group(_) | Snapshot::Member(_) | Snapshot::Category(_) => {}
            }
        }
        if let Snapshot::Member(_) = self.after {
            members.push(MemberId::from(self.object));
        }
        (members, categories)
    }
}

#[cfg(test)]
mod tests;
