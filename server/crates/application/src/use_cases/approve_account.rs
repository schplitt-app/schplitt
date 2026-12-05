//! Use case: an admin approves an account waiting for approval, and its
//! user hears of it by mail (ADR 0004).

use std::sync::Arc;

use domain::{User, UserId};

use crate::policies::AccountApproval;
use crate::ports::{AccountMailer, PendingAccountRepository};
use crate::use_cases::AccountReviewError;

pub struct ApproveAccount {
    accounts: Arc<dyn PendingAccountRepository>,
    approval: AccountApproval,
    mailer: Arc<dyn AccountMailer>,
}

impl ApproveAccount {
    #[must_use]
    pub fn new(
        accounts: Arc<dyn PendingAccountRepository>,
        approval: AccountApproval,
        mailer: Arc<dyn AccountMailer>,
    ) -> Self {
        Self {
            accounts,
            approval,
            mailer,
        }
    }

    /// Approves the account of `user`.
    ///
    /// # Errors
    ///
    /// [`AccountReviewError::Forbidden`] unless `actor` is an admin,
    /// [`AccountReviewError::NotWaiting`] if the account does not wait
    /// (any more), [`AccountReviewError::Storage`].
    pub async fn execute(&self, actor: &User, user: UserId) -> Result<User, AccountReviewError> {
        if !self.approval.is_admin(actor) {
            return Err(AccountReviewError::Forbidden);
        }
        let approved = self
            .accounts
            .approve(user)
            .await?
            .ok_or(AccountReviewError::NotWaiting)?;
        self.mailer.account_approved(&approved);
        Ok(approved)
    }
}

#[cfg(test)]
mod tests;
