//! `AccountRepository` in memory, with the same rules as the database:
//! groups to delete must still have nobody else with an account, every
//! group that stays keeps an owner, and a failing `before_commit` leaves
//! everything as it was.

use async_trait::async_trait;
use domain::{GroupId, Role, UserId};

use super::InMemoryGroupRepository;
use crate::ports::{
    AccountRepository, AccountWriteError, BeforeCommit, ProviderIdentity, RepositoryError,
};

/// The issuer of every user in memory.
pub const ISSUER: &str = "https://auth.example/realms/schplitt";

#[async_trait]
impl AccountRepository for InMemoryGroupRepository {
    async fn identity(&self, user: UserId) -> Result<Option<ProviderIdentity>, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(
            (!state.deleted_users.contains(&user)).then(|| ProviderIdentity {
                issuer: ISSUER.to_owned(),
                subject: user.as_uuid().to_string(),
            }),
        )
    }

    async fn delete(
        &self,
        user: UserId,
        alone_in: &[GroupId],
        before_commit: BeforeCommit<'_>,
    ) -> Result<(), AccountWriteError> {
        self.check()?;
        {
            let state = self.state.lock().unwrap();
            for stored in state.groups.iter().filter(|stored| !stored.deleted) {
                let current = stored.members.iter().filter(|(_, removed)| !removed);
                let others_with_account = current
                    .clone()
                    .any(|(member, _)| member.user.is_some_and(|other| other != user));
                let deleted = alone_in.contains(&stored.group.id) && !others_with_account;
                let owner_left = current
                    .filter(|(member, _)| member.user != Some(user))
                    .any(|(member, _)| member.is_owner());
                let was_member = stored
                    .members
                    .iter()
                    .any(|(member, removed)| !removed && member.user == Some(user));
                if was_member && !deleted && !owner_left {
                    return Err(AccountWriteError::GroupChanged);
                }
            }
        }
        before_commit.await?;
        let mut state = self.state.lock().unwrap();
        for stored in &mut state.groups {
            if alone_in.contains(&stored.group.id) {
                stored.deleted = true;
                stored.group.version += 1;
            }
            for (member, _) in &mut stored.members {
                if member.user == Some(user) {
                    member.user = None;
                    member.role = Role::Member;
                    member.version += 1;
                }
            }
        }
        for stored in &mut state.invites {
            if stored.invite.created_by == Some(user) {
                stored.revoked = true;
                stored.invite.created_by = None;
            }
        }
        state.deleted_users.push(user);
        Ok(())
    }
}
