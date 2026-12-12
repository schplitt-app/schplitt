//! Groups: people who share expenses, with a base currency for balances
//! and the permissions their owners chose (ADR 0004).

use std::fmt;

use uuid::Uuid;

use crate::agent::AgentAccess;
use crate::currency::Currency;
use crate::name::Name;

/// Identifies a group. IDs are UUID version 7.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct GroupId(Uuid);

impl GroupId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for GroupId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for GroupId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// What members who are not owners may do, owners may always do all of
/// it; and whether AI agents may see the group at all.
// Independent switches an owner turns on and off, one column each; an
// enum or bit set would only hide that.
#[allow(clippy::struct_excessive_bools)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct GroupPermissions {
    /// Create invite links.
    pub members_can_invite: bool,
    /// Add, rename and remove placeholders, and remove members who are not
    /// owners.
    pub members_can_manage_members: bool,
    /// Change and delete every expense and payment, not only those they
    /// created or paid.
    pub members_can_edit_all_entries: bool,
    /// How far AI agents may go in the group (ADR 0012), for everyone in
    /// it, owners too; each user's own limit may be lower.
    pub ai_access: AgentAccess,
}

/// Groups trust their members unless an owner decides otherwise.
impl Default for GroupPermissions {
    fn default() -> Self {
        Self {
            members_can_invite: true,
            members_can_manage_members: true,
            members_can_edit_all_entries: true,
            ai_access: AgentAccess::DEFAULT,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Group {
    pub id: GroupId,
    pub name: Name,
    /// Balances and settlements are in this currency (ADR 0003).
    pub base_currency: Currency,
    pub permissions: GroupPermissions,
    /// Increases with every change; writes name the version they saw
    /// (optimistic concurrency, ADR 0007).
    pub version: i64,
}

impl Group {
    /// Most current members a group may have, placeholders included: a
    /// technical bound for a group that is misused. Members with an account
    /// have a lower limit that the operator sets (`MAX_GROUP_MEMBERS`).
    /// Members who left do not count.
    pub const MAX_MEMBERS: usize = 500;
}
