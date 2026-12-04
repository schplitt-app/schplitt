//! Port: the net balances of a group's members (ADR 0005).

use async_trait::async_trait;
use domain::{Balances, GroupId};

use crate::ports::RepositoryError;

#[async_trait]
pub trait BalanceRepository: Send + Sync {
    /// Every member's net balance in the group's base currency, from the
    /// expenses and payments that are not deleted: what they paid minus
    /// what they owe, plus what they sent minus what they received. The
    /// currency and the sums come from one snapshot. `None` if the group
    /// does not exist or was deleted.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails or the balances do not add
    /// up to zero.
    async fn balances(&self, group: GroupId) -> Result<Option<Balances>, RepositoryError>;
}
