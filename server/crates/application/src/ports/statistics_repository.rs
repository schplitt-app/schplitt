//! Port: sums of a group's expenses for statistics (ADR 0006).

use async_trait::async_trait;
use domain::{GroupId, Statistics, StatisticsFilter};

use crate::ports::RepositoryError;

#[async_trait]
pub trait StatisticsRepository: Send + Sync {
    /// Sums in the group's base currency of the expenses that are not
    /// deleted and that the filter lets through: whole expenses, or only
    /// the filter's member's shares; payments do not count. The currency
    /// and the sums come from one snapshot. `None` if the group does not
    /// exist or was deleted.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails or a sum does not fit
    /// into `i64`.
    async fn statistics(
        &self,
        group: GroupId,
        filter: &StatisticsFilter,
    ) -> Result<Option<Statistics>, RepositoryError>;
}
