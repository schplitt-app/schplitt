//! Use case: an admin declines an account waiting for approval. The
//! account is deleted like `DeleteAccount` does, at the identity provider
//! too where Schplitt may; its identity never gets a user again, and its
//! user hears of it by mail (ADR 0004).

use std::sync::Arc;

use domain::{User, UserId};

use crate::policies::AccountApproval;
use crate::ports::{AccountMailer, PendingAccountRepository};
use crate::use_cases::{AccountReviewError, DeleteAccount, DeleteAccountError};

pub struct RejectAccount {
    accounts: Arc<dyn PendingAccountRepository>,
    delete_account: Arc<DeleteAccount>,
    approval: AccountApproval,
    mailer: Arc<dyn AccountMailer>,
}

impl RejectAccount {
    #[must_use]
    pub fn new(
        accounts: Arc<dyn PendingAccountRepository>,
        delete_account: Arc<DeleteAccount>,
        approval: AccountApproval,
        mailer: Arc<dyn AccountMailer>,
    ) -> Self {
        Self {
            accounts,
            delete_account,
            approval,
            mailer,
        }
    }

    /// Declines and deletes the account of `user`.
    ///
    /// # Errors
    ///
    /// [`AccountReviewError::Forbidden`] unless `actor` is an admin,
    /// [`AccountReviewError::NotWaiting`] if the account does not wait or
    /// is an admin's, [`AccountReviewError::InGroups`] if the user is the
    /// only owner of a group with other members,
    /// [`AccountReviewError::ProviderUnavailable`],
    /// [`AccountReviewError::Storage`].
    pub async fn execute(&self, actor: &User, user: UserId) -> Result<(), AccountReviewError> {
        if !self.approval.is_admin(actor) {
            return Err(AccountReviewError::Forbidden);
        }
        // Admins need no approval, so they cannot be declined either.
        let waiting = self.accounts.find(user).await?;
        if waiting.is_none_or(|waiting| self.approval.is_admin(&waiting)) {
            return Err(AccountReviewError::NotWaiting);
        }
        // From here on, nobody can approve the account any more.
        let declined = self
            .accounts
            .decline(user)
            .await?
            .ok_or(AccountReviewError::NotWaiting)?;
        self.delete_account
            .execute(user)
            .await
            .map_err(|error| match error {
                DeleteAccountError::SoleOwner | DeleteAccountError::GroupChanged => {
                    AccountReviewError::InGroups
                }
                DeleteAccountError::ProviderUnavailable(reason) => {
                    AccountReviewError::ProviderUnavailable(reason)
                }
                DeleteAccountError::Storage(error) => error.into(),
            })?;
        self.mailer.account_rejected(&declined);
        Ok(())
    }
}

#[cfg(test)]
mod tests;
