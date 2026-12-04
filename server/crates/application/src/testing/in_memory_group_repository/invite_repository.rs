//! The invites of [`InMemoryGroupRepository`]. Time stands still at
//! [`NOW`]; tests let invites expire with
//! [`InMemoryGroupRepository::expire_invite`].

use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use domain::{GroupId, Invite, InviteId, Member, MemberId, NewInvite, Role, User, UserId};

use super::{InMemoryGroupRepository, State, StoredInvite};
use crate::ports::{
    CreatedInvite, InviteRepository, InviteToken, JoinError, Membership, RepositoryError,
    WriteError,
};

/// When every in-memory invite is created: 2026-11-01 12:00 UTC.
pub const NOW: DateTime<Utc> = DateTime::from_timestamp(1_793_534_400, 0).unwrap();

impl State {
    fn live(&self, stored: &StoredInvite) -> bool {
        let invite = &stored.invite;
        let group_exists = self
            .groups
            .iter()
            .any(|group| group.group.id == invite.group && !group.deleted);
        !stored.revoked
            && !stored.expired
            && invite.max_uses.is_none_or(|max| invite.uses < max.get())
            && group_exists
    }
}

impl State {
    fn create_invite(
        &mut self,
        group: GroupId,
        invite: &NewInvite,
        by: UserId,
    ) -> Result<CreatedInvite, WriteError> {
        let stored = self.group(group)?;
        if let Some(placeholder) = invite.placeholder() {
            let free = stored.members.iter().any(|(member, removed)| {
                member.id == placeholder && !removed && member.is_placeholder()
            });
            if !free {
                return Err(WriteError::NotFound);
            }
        }
        let id = InviteId::from_uuid(self.next_id());
        let created = Invite {
            id,
            group,
            created_by: Some(by),
            placeholder: invite.placeholder(),
            max_uses: invite.max_uses(),
            uses: 0,
            created_at: NOW,
            expires_at: NOW + TimeDelta::hours(i64::from(invite.lifetime().hours())),
        };
        let token = format!("invite-token-{id}");
        self.invites.push(StoredInvite {
            invite: created.clone(),
            token: token.clone(),
            revoked: false,
            expired: false,
        });
        Ok(CreatedInvite {
            invite: created,
            token: InviteToken::new(token),
        })
    }
}

impl InMemoryGroupRepository {
    /// From now on the invite counts as expired.
    ///
    /// # Panics
    ///
    /// If the invite does not exist.
    pub fn expire_invite(&self, id: InviteId) {
        let mut state = self.state.lock().unwrap();
        let stored = state
            .invites
            .iter_mut()
            .find(|stored| stored.invite.id == id)
            .unwrap();
        stored.expired = true;
    }

    /// Creates an invite without going through the async port.
    ///
    /// # Panics
    ///
    /// If the group or the placeholder does not exist.
    pub fn invite_now(&self, group: GroupId, invite: &NewInvite, by: &User) -> CreatedInvite {
        let mut state = self.state.lock().unwrap();
        state.create_invite(group, invite, by.id).unwrap()
    }

    /// The invite as stored, also when revoked or expired.
    ///
    /// # Panics
    ///
    /// If the invite does not exist.
    #[must_use]
    pub fn stored_invite(&self, id: InviteId) -> Invite {
        let state = self.state.lock().unwrap();
        state
            .invites
            .iter()
            .find(|stored| stored.invite.id == id)
            .unwrap()
            .invite
            .clone()
    }
}

#[async_trait]
impl InviteRepository for InMemoryGroupRepository {
    async fn create(
        &self,
        group: GroupId,
        invite: &NewInvite,
        by: UserId,
    ) -> Result<CreatedInvite, WriteError> {
        self.check()?;
        self.state.lock().unwrap().create_invite(group, invite, by)
    }

    async fn list_live(&self, group: GroupId) -> Result<Vec<Invite>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .invites
            .iter()
            .filter(|stored| stored.invite.group == group && state.live(stored))
            .map(|stored| stored.invite.clone())
            .collect())
    }

    async fn find(&self, group: GroupId, id: InviteId) -> Result<Option<Invite>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .invites
            .iter()
            .find(|stored| {
                stored.invite.group == group && stored.invite.id == id && !stored.revoked
            })
            .map(|stored| stored.invite.clone()))
    }

    async fn revoke(&self, group: GroupId, id: InviteId, _by: UserId) -> Result<(), WriteError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let stored = state
            .invites
            .iter_mut()
            .find(|stored| {
                stored.invite.group == group && stored.invite.id == id && !stored.revoked
            })
            .ok_or(WriteError::NotFound)?;
        stored.revoked = true;
        Ok(())
    }

    async fn find_live_by_token(&self, token: &str) -> Result<Option<Invite>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state
            .invites
            .iter()
            .find(|stored| stored.token == token && state.live(stored))
            .map(|stored| stored.invite.clone()))
    }

    async fn join(&self, invite: &Invite, user: &User) -> Result<Membership, JoinError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        let live = state
            .invites
            .iter()
            .any(|stored| stored.invite.id == invite.id && state.live(stored));
        if !live {
            return Err(JoinError::Unusable);
        }
        let new_id = MemberId::from_uuid(state.next_id());
        let group = state.group(invite.group).map_err(|_| JoinError::Unusable)?;
        let existing = group
            .members
            .iter_mut()
            .find(|(member, _)| member.user == Some(user.id));
        let member = match (invite.placeholder, existing) {
            (Some(_), Some(_)) => return Err(JoinError::AlreadyMember),
            (Some(placeholder), None) => {
                let (member, _) = group
                    .members
                    .iter_mut()
                    .find(|(member, removed)| {
                        member.id == placeholder && !removed && member.is_placeholder()
                    })
                    .ok_or(JoinError::Unusable)?;
                member.user = Some(user.id);
                member.display_name.clone_from(&user.display_name);
                member.version += 1;
                member.id
            }
            (None, Some((member, false))) => {
                return Ok(Membership {
                    group: invite.group,
                    member: member.id,
                    joined: false,
                });
            }
            (None, Some((member, removed))) => {
                *removed = false;
                member.role = Role::Member;
                member.version += 1;
                member.id
            }
            (None, None) => {
                group.members.push((
                    Member {
                        id: new_id,
                        user: Some(user.id),
                        display_name: user.display_name.clone(),
                        role: Role::Member,
                        version: 1,
                    },
                    false,
                ));
                new_id
            }
        };
        let stored = state
            .invites
            .iter_mut()
            .find(|stored| stored.invite.id == invite.id)
            .ok_or(JoinError::Unusable)?;
        stored.invite.uses += 1;
        Ok(Membership {
            group: invite.group,
            member,
            joined: true,
        })
    }
}
