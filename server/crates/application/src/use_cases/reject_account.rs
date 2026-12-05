//! Use case: an admin declines an account waiting for approval. The
//! account is deleted, at the identity provider too where Schplitt may,
//! and its user hears of it by mail (ADR 0004).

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
    /// [`AccountReviewError::NotWaiting`] if the account does not wait,
    /// [`AccountReviewError::InGroups`],
    /// [`AccountReviewError::ProviderUnavailable`],
    /// [`AccountReviewError::Storage`].
    pub async fn execute(&self, actor: &User, user: UserId) -> Result<(), AccountReviewError> {
        if !self.approval.is_admin(actor) {
            return Err(AccountReviewError::Forbidden);
        }
        let declined = self
            .accounts
            .find(user)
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
