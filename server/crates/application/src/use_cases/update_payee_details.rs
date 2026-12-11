//! Use case: users save where they want to be paid back (ADR 0011).

use std::sync::Arc;

use domain::{PayeeDetails, UserId};

use crate::ports::{PayeeRepository, RepositoryError};

pub struct UpdatePayeeDetails {
    payees: Arc<dyn PayeeRepository>,
}

impl UpdatePayeeDetails {
    #[must_use]
    pub fn new(payees: Arc<dyn PayeeRepository>) -> Self {
        Self { payees }
    }

    /// Replaces what `user`, the signed-in user, saved with `details`;
    /// empty details delete it.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn execute(
        &self,
        user: UserId,
        details: PayeeDetails,
    ) -> Result<PayeeDetails, RepositoryError> {
        self.payees.save(user, &details).await?;
        Ok(details)
    }
}
