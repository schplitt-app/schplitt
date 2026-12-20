//! What a member may do in their group (ADR 0004). Owners may do
//! everything; the group's permissions decide what other members may do.

use domain::{AgentAccess, Category, Expense, Invite, Member, Payment, UserId};

use crate::ports::GroupWithMembers;

/// A user's access to a group they are a member of.
#[derive(Debug, Clone, Copy)]
pub struct GroupAccess<'a> {
    group: &'a GroupWithMembers,
    me: &'a Member,
}

impl<'a> GroupAccess<'a> {
    /// `None` if the user is not a member of the group; such users must not
    /// learn that it exists.
    #[must_use]
    pub fn of(user: UserId, group: &'a GroupWithMembers) -> Option<Self> {
        group.member_of_user(user).map(|me| Self { group, me })
    }

    /// The user's own member.
    #[must_use]
    pub const fn me(&self) -> &'a Member {
        self.me
    }

    /// Rename the group, change its base currency or permissions, delete it.
    #[must_use]
    pub fn can_change_settings(&self) -> bool {
        self.me.is_owner()
    }

    /// Make members owners or owners members.
    #[must_use]
    pub fn can_change_roles(&self) -> bool {
        self.me.is_owner()
    }

    #[must_use]
    pub fn can_add_placeholders(&self) -> bool {
        self.can_manage_members()
    }

    /// Users bring their name from the identity provider, so only
    /// placeholders have one to change.
    #[must_use]
    pub fn can_rename_placeholders(&self) -> bool {
        self.can_manage_members()
    }

    /// Everyone may leave; owners are only removed by owners.
    #[must_use]
    pub fn can_remove(&self, target: &Member) -> bool {
        if target.id == self.me.id {
            return true;
        }
        if target.is_owner() {
            return self.me.is_owner();
        }
        self.can_manage_members()
    }

    /// Create invite links and see the group's invites.
    #[must_use]
    pub fn can_invite(&self) -> bool {
        self.me.is_owner() || self.group.group.permissions.members_can_invite
    }

    /// Create personal invites, which hand a placeholder to whoever
    /// accepts them: inviting and managing members at once.
    #[must_use]
    pub fn can_invite_for_placeholders(&self) -> bool {
        self.can_invite() && self.can_manage_members()
    }

    /// Owners revoke every invite, members those they created.
    #[must_use]
    pub fn can_revoke(&self, invite: &Invite) -> bool {
        self.me.is_owner() || (invite.created_by.is_some() && invite.created_by == self.me.user)
    }

    /// Rename and delete a group's own category: owners, its creator, and
    /// everyone if members may edit all entries. Every member may add
    /// categories (ADR 0005).
    #[must_use]
    pub fn can_change_category(&self, category: &Category) -> bool {
        !category.is_built_in()
            && (self.can_edit_all_entries() || category.created_by == Some(self.me.id))
    }

    /// Delete and restore built-in categories, which nobody added: owners,
    /// and everyone if members may edit all entries (ADR 0005).
    #[must_use]
    pub fn can_change_built_in_categories(&self) -> bool {
        self.can_edit_all_entries()
    }

    /// Change and delete an expense: owners, the member who recorded it,
    /// every member who paid for it (ADR 0005), and everyone if members may edit all entries. Every
    /// member may record expenses, also those others paid (ADR 0005).
    #[must_use]
    pub fn can_change_expense(&self, expense: &Expense) -> bool {
        self.can_edit_all_entries()
            || expense.created_by == Some(self.me.id)
            || expense.details.payers.contains(self.me.id)
    }

    /// Change and delete a payment: owners, the member who recorded it,
    /// sender and receiver, and everyone if members may edit all entries.
    /// Every member may record payments (ADR 0005).
    #[must_use]
    pub fn can_change_payment(&self, payment: &Payment) -> bool {
        self.can_edit_all_entries()
            || payment.created_by == Some(self.me.id)
            || payment.details.from == self.me.id
            || payment.details.to == self.me.id
    }

    /// Whether the expense is one of the member's own: recorded or paid
    /// by them. AI agents limited to own entries change only these
    /// (ADR 0012).
    #[must_use]
    pub fn owns_expense(&self, expense: &Expense) -> bool {
        expense.created_by == Some(self.me.id) || expense.details.payers.contains(self.me.id)
    }

    /// Whether the payment is one of the member's own: recorded, sent or
    /// received by them.
    #[must_use]
    pub fn owns_payment(&self, payment: &Payment) -> bool {
        payment.created_by == Some(self.me.id)
            || payment.details.from == self.me.id
            || payment.details.to == self.me.id
    }

    /// How far the user's AI agents may go in this group: the lower of the
    /// user's and the group's limit (ADR 0012).
    #[must_use]
    pub fn agent_access(&self, user_limit: AgentAccess) -> AgentAccess {
        user_limit.within(self.group.group.permissions.ai_access)
    }

    /// Whether an agent with `access` may change the expense: only what
    /// the member may change themselves, and others' entries only with
    /// [`AgentAccess::EditAll`].
    #[must_use]
    pub fn agent_may_change_expense(&self, access: AgentAccess, expense: &Expense) -> bool {
        self.can_change_expense(expense) && access.may_change(self.owns_expense(expense))
    }

    /// As [`Self::agent_may_change_expense`], for payments.
    #[must_use]
    pub fn agent_may_change_payment(&self, access: AgentAccess, payment: &Payment) -> bool {
        self.can_change_payment(payment) && access.may_change(self.owns_payment(payment))
    }

    fn can_edit_all_entries(&self) -> bool {
        self.me.is_owner() || self.group.group.permissions.members_can_edit_all_entries
    }

    fn can_manage_members(&self) -> bool {
        self.me.is_owner() || self.group.group.permissions.members_can_manage_members
    }
}

#[cfg(test)]
mod tests;
