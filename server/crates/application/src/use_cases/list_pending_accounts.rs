//! Use case: admins see the accounts waiting for approval (ADR 0004).

use std::sync::Arc;

use domain::User;

use crate::policies::AccountApproval;
use crate::ports::{PendingAccount, PendingAccountRepository};
use crate::use_cases::AccountReviewError;

pub struct ListPendingAccounts {
    accounts: Arc<dyn PendingAccountRepository>,
    approval: AccountApproval,
}

impl ListPendingAccounts {
    #[must_use]
    pub fn new(accounts: Arc<dyn PendingAccountRepository>, approval: AccountApproval) -> Self {
        Self { accounts, approval }
    }

    /// The accounts waiting, oldest first.
    ///
    /// # Errors
    ///
    /// [`AccountReviewError::Forbidden`] unless `actor` is an admin,
    /// [`AccountReviewError::Storage`].
    pub async fn execute(&self, actor: &User) -> Result<Vec<PendingAccount>, AccountReviewError> {
        if !self.approval.is_admin(actor) {
            return Err(AccountReviewError::Forbidden);
        }
        Ok(self.accounts.list().await?)
    }
}
