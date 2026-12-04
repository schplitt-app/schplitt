//! Use case: users delete their account (ADR 0004). Their memberships stay
//! as placeholders with their name, groups where nobody else has an
//! account are deleted, and so is the account at the identity provider
//! if Schplitt may delete it there.

use std::sync::Arc;

use domain::{Group, UserId};

use crate::ports::{
    AccountRepository, AccountWriteError, BeforeCommit, GroupRepository, ProviderAccounts,
    ProviderIdentity, RepositoryError,
};

/// What deleting the account would do.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AccountDeletion {
    /// Groups without another member with an account; they are deleted.
    pub deleted_groups: Vec<Group>,
    /// Groups the user is the only owner of, with other members who have
    /// an account. The user must make one of them owner first.
    pub blocking_groups: Vec<Group>,
    /// Whether the account at the identity provider is deleted too.
    pub provider_account: bool,
}

/// The account is gone.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AccountDeleted {
    /// Whether the account at the identity provider is gone too; if not,
    /// the user deletes it there.
    pub provider_account: bool,
}

#[derive(Debug, thiserror::Error)]
pub enum DeleteAccountError {
    /// The user is the only owner of a group with other members who have
    /// an account; nothing was deleted.
    #[error("the user is the only owner of a group with other members")]
    SoleOwner,
    /// A group changed while deleting; nothing was deleted, and trying
    /// again sees the change.
    #[error("a group changed meanwhile")]
    GroupChanged,
    /// The identity provider did not delete the account; nothing was
    /// deleted.
    #[error("the identity provider did not delete the account")]
    ProviderUnavailable(String),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

pub struct DeleteAccount {
    groups: Arc<dyn GroupRepository>,
    accounts: Arc<dyn AccountRepository>,
    /// `None` if Schplitt may not delete accounts at the provider.
    provider: Option<Arc<dyn ProviderAccounts>>,
}

impl DeleteAccount {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        accounts: Arc<dyn AccountRepository>,
        provider: Option<Arc<dyn ProviderAccounts>>,
    ) -> Self {
        Self {
            groups,
            accounts,
            provider,
        }
    }

    /// What deleting the account of `user` would do; changes nothing.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails or the user is gone.
    pub async fn preview(&self, user: UserId) -> Result<AccountDeletion, RepositoryError> {
        let identity = self.identity(user).await?;
        self.plan(user, &identity).await
    }

    /// Deletes the account of `user`, all or nothing.
    ///
    /// # Errors
    ///
    /// See [`DeleteAccountError`].
    pub async fn execute(&self, user: UserId) -> Result<AccountDeleted, DeleteAccountError> {
        let identity = self.identity(user).await?;
        let plan = self.plan(user, &identity).await?;
        if !plan.blocking_groups.is_empty() {
            return Err(DeleteAccountError::SoleOwner);
        }
        let alone_in: Vec<_> = plan.deleted_groups.iter().map(|group| group.id).collect();
        let before_commit: BeforeCommit<'_> = match &self.provider {
            Some(provider) if plan.provider_account => Box::pin(provider.delete(&identity)),
            _ => Box::pin(async { Ok(()) }),
        };
        match self.accounts.delete(user, &alone_in, before_commit).await {
            Ok(()) => Ok(AccountDeleted {
                provider_account: plan.provider_account,
            }),
            Err(AccountWriteError::GroupChanged) => Err(DeleteAccountError::GroupChanged),
            Err(AccountWriteError::Provider(error)) => {
                Err(DeleteAccountError::ProviderUnavailable(error.0))
            }
            Err(AccountWriteError::Storage(error)) => Err(error.into()),
        }
    }

    async fn identity(&self, user: UserId) -> Result<ProviderIdentity, RepositoryError> {
        self.accounts
            .identity(user)
            .await?
            .ok_or_else(|| RepositoryError("user missing while deleting the account".into()))
    }

    async fn plan(
        &self,
        user: UserId,
        identity: &ProviderIdentity,
    ) -> Result<AccountDeletion, RepositoryError> {
        let mut deleted_groups = Vec::new();
        let mut blocking_groups = Vec::new();
        for summary in self.groups.list_for_user(user).await? {
            // Deleted since the list was read.
            let Some(group) = self.groups.find(summary.group.id).await? else {
                continue;
            };
            let others_with_account = group
                .members
                .iter()
                .any(|member| member.user.is_some_and(|other| other != user));
            let sole_owner = group
                .member_of_user(user)
                .is_some_and(domain::Member::is_owner)
                && group.owner_count() == 1;
            if !others_with_account {
                deleted_groups.push(group.group);
            } else if sole_owner {
                blocking_groups.push(group.group);
            }
        }
        Ok(AccountDeletion {
            deleted_groups,
            blocking_groups,
            provider_account: self
                .provider
                .as_ref()
                .is_some_and(|provider| provider.manages(identity)),
        })
    }
}

#[cfg(test)]
mod tests;
