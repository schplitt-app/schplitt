//! `GroupRepository`, `InviteRepository`, `CategoryRepository`,
//! `ExpenseRepository`, `PaymentRepository`, `EntryRepository`, `BalanceRepository`,
//! `ReceiptRepository`, `StatisticsRepository`, `SyncRepository`,
//! `MutedGroupRepository`, `AccountRepository` and `ReminderRepository`
//! in memory, with the same rules as the database: versions, deleted rows,
//! the last owner, the base currency lock, when invites are live, category
//! names that differ, and which removed members a group still shows.

pub mod account_repository;
pub mod category_repository;
pub mod entry_repository;
pub mod expense_repository;
pub mod invite_repository;
pub mod muted_group_repository;
pub mod payment_repository;
pub mod receipt_repository;
pub mod reminder_repository;
pub mod sync_repository;

use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;
use domain::{Group, GroupId, GroupPermissions, Member, MemberId, Name, Role, User, UserId};
use uuid::Uuid;

use crate::ports::{
    GroupRepository, GroupSummary, GroupWithMembers, NewGroup, RepositoryError, WriteError,
};

#[derive(Default)]
pub struct InMemoryGroupRepository {
    state: Mutex<State>,
    /// Every call fails with a storage error while set.
    pub broken: AtomicBool,
    /// The agent each write of an expense or payment came through
    /// (`crate::acting`), in order; `None` for the user's own.
    pub agents: Mutex<Vec<Option<domain::ActingAgent>>>,
}

impl InMemoryGroupRepository {
    /// Notes the agent a write comes through, as the database marks it.
    fn note_agent(&self) {
        self.agents.lock().unwrap().push(crate::acting::current());
    }
}

#[derive(Default)]
struct State {
    next_id: u128,
    groups: Vec<StoredGroup>,
    invites: Vec<StoredInvite>,
    categories: Vec<category_repository::StoredCategory>,
    expenses: Vec<expense_repository::StoredExpense>,
    payments: Vec<payment_repository::StoredPayment>,
    receipts: Vec<receipt_repository::StoredReceiptRow>,
    /// Members who muted their group.
    muted: Vec<(GroupId, MemberId)>,
    /// Users whose account is deleted.
    deleted_users: Vec<UserId>,
    reminders: Vec<reminder_repository::StoredReminder>,
    /// How far tests moved the clock of reminders past
    /// [`NOW`](invite_repository::NOW).
    elapsed: chrono::TimeDelta,
}

struct StoredInvite {
    invite: domain::Invite,
    token: String,
    revoked: bool,
    expired: bool,
}

struct StoredGroup {
    group: Group,
    deleted: bool,
    has_entries: bool,
    /// Including removed members.
    members: Vec<(Member, bool)>,
}

impl State {
    fn next_id(&mut self) -> Uuid {
        self.next_id += 1;
        Uuid::from_u128(0x1000 + self.next_id)
    }

    fn group(&mut self, id: GroupId) -> Result<&mut StoredGroup, WriteError> {
        self.groups
            .iter_mut()
            .find(|stored| stored.group.id == id && !stored.deleted)
            .ok_or(WriteError::NotFound)
    }

    /// The group with its members, if it exists and is not deleted.
    fn group_with_members(&self, id: GroupId) -> Option<GroupWithMembers> {
        let stored = self
            .groups
            .iter()
            .find(|stored| stored.group.id == id && !stored.deleted)?;
        Some(stored.with_members())
    }

    /// Whether the group has expenses or payments that are not deleted.
    fn has_entries(&self, id: GroupId) -> bool {
        self.groups
            .iter()
            .any(|stored| stored.group.id == id && stored.has_entries)
            || self.has_expenses(id)
            || self.has_payments(id)
    }
}

impl State {
    /// Revokes the group's invites that match, for good (ADR 0004).
    fn revoke_invites(&mut self, group: GroupId, matches: impl Fn(&domain::Invite) -> bool) {
        for stored in &mut self.invites {
            if stored.invite.group == group && matches(&stored.invite) {
                stored.revoked = true;
            }
        }
    }
}

impl StoredGroup {
    fn with_members(&self) -> GroupWithMembers {
        let mut members: Vec<Member> = self
            .members
            .iter()
            .filter(|(_, removed)| !removed)
            .map(|(member, _)| member.clone())
            .collect();
        members.sort_by_key(|member| member.id);
        GroupWithMembers {
            group: self.group.clone(),
            members,
        }
    }

    fn is_current(&self, id: MemberId) -> bool {
        self.members
            .iter()
            .any(|(member, removed)| member.id == id && !removed)
    }

    fn member(&mut self, id: MemberId, version: i64) -> Result<&mut Member, WriteError> {
        let member = self
            .members
            .iter_mut()
            .find(|(member, removed)| member.id == id && !removed)
            .map(|(member, _)| member)
            .ok_or(WriteError::NotFound)?;
        if member.version != version {
            return Err(WriteError::VersionConflict);
        }
        Ok(member)
    }

    /// Owners left if `id` stepped down or left.
    fn owners_without(&self, id: MemberId) -> usize {
        self.members
            .iter()
            .filter(|(member, removed)| !removed && member.is_owner() && member.id != id)
            .count()
    }
}

/// Whether members who are not owners may create such an invite.
fn allowed(permissions: GroupPermissions, invite: &domain::Invite) -> bool {
    permissions.members_can_invite
        && (invite.placeholder.is_none() || permissions.members_can_manage_members)
}

impl InMemoryGroupRepository {
    /// From now on the group counts as having expenses or payments.
    ///
    /// # Panics
    ///
    /// If the group does not exist.
    pub fn add_entries(&self, group: GroupId) {
        let mut state = self.state.lock().unwrap();
        state.group(group).unwrap().has_entries = true;
    }

    /// Adds a user with an account, the way accepting an invite will.
    ///
    /// # Panics
    ///
    /// If the group does not exist.
    pub fn add_user(&self, group: GroupId, user: &User, role: Role) -> Member {
        let mut state = self.state.lock().unwrap();
        let member = Member {
            id: MemberId::from_uuid(state.next_id()),
            user: Some(user.id),
            display_name: user.display_name.clone(),
            role,
            version: 1,
        };
        state
            .group(group)
            .unwrap()
            .members
            .push((member.clone(), false));
        member
    }

    /// Creates a group without going through the async port.
    ///
    /// # Panics
    ///
    /// If another test thread panicked while holding the lock.
    pub fn seed(&self, new: &NewGroup, owner: &User) -> GroupWithMembers {
        let mut state = self.state.lock().unwrap();
        let group = Group {
            id: new
                .id
                .unwrap_or_else(|| GroupId::from_uuid(state.next_id())),
            name: new.name.clone(),
            base_currency: new.base_currency,
            permissions: new.permissions,
            version: 1,
        };
        let owner_user = owner.id;
        let owner = Member {
            id: new
                .owner_member
                .unwrap_or_else(|| MemberId::from_uuid(state.next_id())),
            user: Some(owner.id),
            display_name: owner.display_name.clone(),
            role: Role::Owner,
            version: 1,
        };
        let stored = StoredGroup {
            group,
            deleted: false,
            has_entries: false,
            members: vec![(owner, false)],
        };
        let created = stored.with_members();
        let (id, owner) = (stored.group.id, owner_user);
        state.groups.push(stored);
        for category in &new.categories {
            state.add_new_category(id, category, owner);
        }
        created
    }

    /// Adds a placeholder without going through the async port.
    ///
    /// # Panics
    ///
    /// If the group does not exist.
    pub fn add_placeholder_now(&self, group: GroupId, name: &str) -> Member {
        let mut state = self.state.lock().unwrap();
        let member = Member {
            id: MemberId::from_uuid(state.next_id()),
            user: None,
            display_name: name.to_owned(),
            role: Role::Member,
            version: 1,
        };
        state
            .group(group)
            .unwrap()
            .members
            .push((member.clone(), false));
        member
    }

    /// The group with its current members, without going through the
    /// async port.
    ///
    /// # Panics
    ///
    /// If the group does not exist or was deleted.
    #[must_use]
    pub fn group_now(&self, id: GroupId) -> GroupWithMembers {
        let state = self.state.lock().unwrap();
        state.group_with_members(id).unwrap()
    }

    fn check(&self) -> Result<(), RepositoryError> {
        if self.broken.load(Ordering::SeqCst) {
            return Err(RepositoryError("storage is broken".into()));
        }
        Ok(())
    }
}

#[async_trait]
impl GroupRepository for InMemoryGroupRepository {
    async fn create(&self, group: &NewGroup, owner: &User) -> Result<GroupWithMembers, WriteError> {
        self.check()?;
        {
            let state = self.state.lock().unwrap();
            let group_taken = group
                .id
                .is_some_and(|id| state.groups.iter().any(|stored| stored.group.id == id));
            let member_taken = group.owner_member.is_some_and(|id| {
                state
                    .groups
                    .iter()
                    .flat_map(|stored| &stored.members)
                    .any(|(member, _)| member.id == id)
            });
            if group_taken || member_taken {
                return Err(WriteError::IdTaken);
            }
        }
        Ok(self.seed(group, owner))
    }

    async fn list_for_user(&self, user: UserId) -> Result<Vec<GroupSummary>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let mut groups: Vec<GroupSummary> = state
            .groups
            .iter()
            .filter(|stored| !stored.deleted)
            .filter_map(|stored| {
                let group = stored.with_members();
                let member = group.member_of_user(user)?;
                Some(GroupSummary {
                    balance: state.net_balance(group.group.id, member.id),
                    role: member.role,
                    group: group.group,
                })
            })
            .collect();
        groups.sort_by(|a, b| a.group.name.as_str().cmp(b.group.name.as_str()));
        Ok(groups)
    }

    async fn find(&self, id: GroupId) -> Result<Option<GroupWithMembers>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state.group_with_members(id))
    }

    async fn removed_members(&self, id: GroupId) -> Result<Vec<Member>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        let Some(stored) = state.groups.iter().find(|stored| stored.group.id == id) else {
            return Ok(Vec::new());
        };
        let mut removed: Vec<Member> = stored
            .members
            .iter()
            .filter(|(member, removed)| {
                *removed && (state.involved(id, member.id) || state.pays(id, member.id))
            })
            .map(|(member, _)| member.clone())
            .collect();
        removed.sort_by_key(|member| member.id);
        Ok(removed)
    }

    async fn update(&self, group: &Group, _by: UserId) -> Result<Group, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let has_entries = state.has_entries(group.id);
        let stored = state.group(group.id)?;
        if stored.group.version != group.version {
            return Err(WriteError::VersionConflict);
        }
        if has_entries && stored.group.base_currency != group.base_currency {
            return Err(WriteError::HasEntries);
        }
        stored.group = Group {
            version: group.version + 1,
            ..group.clone()
        };
        let updated = stored.group.clone();
        let owners: Vec<UserId> = stored
            .with_members()
            .members
            .iter()
            .filter(|member| member.is_owner())
            .filter_map(|member| member.user)
            .collect();
        let permissions = updated.permissions;
        state.revoke_invites(group.id, |invite| {
            let by_owner = invite
                .created_by
                .is_some_and(|creator| owners.contains(&creator));
            !by_owner && !allowed(permissions, invite)
        });
        Ok(updated)
    }

    async fn delete(&self, id: GroupId, version: i64, _by: UserId) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let stored = state.group(id)?;
        if stored.group.version != version {
            return Err(WriteError::VersionConflict);
        }
        stored.deleted = true;
        stored.group.version += 1;
        Ok(())
    }

    async fn add_placeholder(
        &self,
        group: GroupId,
        id: Option<MemberId>,
        name: &Name,
        _by: UserId,
    ) -> Result<Member, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.group(group)?;
        let taken = |id: MemberId| {
            state
                .groups
                .iter()
                .any(|stored| stored.members.iter().any(|(member, _)| member.id == id))
        };
        if id.is_some_and(taken) {
            return Err(WriteError::IdTaken);
        }
        let member = Member {
            id: id.unwrap_or_else(|| MemberId::from_uuid(state.next_id())),
            user: None,
            display_name: name.as_str().to_owned(),
            role: Role::Member,
            version: 1,
        };
        state.group(group)?.members.push((member.clone(), false));
        Ok(member)
    }

    async fn update_member(
        &self,
        group: GroupId,
        member: &Member,
        _by: UserId,
    ) -> Result<Member, WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let stored = state.group(group)?;
        let owners_left = stored.owners_without(member.id);
        let current = stored.member(member.id, member.version)?;
        if current.is_owner() && member.role != Role::Owner && owners_left == 0 {
            return Err(WriteError::LastOwner);
        }
        if current.is_placeholder() {
            current.display_name.clone_from(&member.display_name);
        }
        current.role = member.role;
        current.version += 1;
        let updated = current.clone();
        if updated.role == Role::Member {
            let permissions = stored.group.permissions;
            let user = updated.user;
            state.revoke_invites(group, |invite| {
                invite.created_by.is_some()
                    && invite.created_by == user
                    && !allowed(permissions, invite)
            });
        }
        Ok(updated)
    }

    async fn remove_member(
        &self,
        group: GroupId,
        member: MemberId,
        version: i64,
        _by: UserId,
    ) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let stored = state.group(group)?;
        let owners_left = stored.owners_without(member);
        let current = stored.member(member, version)?;
        if current.is_owner() && owners_left == 0 {
            return Err(WriteError::LastOwner);
        }
        current.role = Role::Member;
        current.version += 1;
        let user = current.user;
        let removed = stored
            .members
            .iter_mut()
            .find(|(candidate, _)| candidate.id == member)
            .map(|(_, removed)| removed)
            .ok_or(WriteError::NotFound)?;
        *removed = true;
        state.revoke_invites(group, |invite| {
            invite.created_by.is_some() && invite.created_by == user
        });
        Ok(())
    }
}
