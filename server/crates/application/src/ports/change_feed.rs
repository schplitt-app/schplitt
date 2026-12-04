//! Port: what members may be notified about, in the order it happened:
//! changes of expenses and payments, joins and payment reminders
//! (ADR 0008).

use async_trait::async_trait;
use domain::NotificationEvent;

use crate::ports::RepositoryError;

#[async_trait]
pub trait ChangeFeed: Send + Sync {
    /// The events since the last call, which no later call returns again,
    /// even if the caller fails to deliver them: notifications reach a
    /// device at most once. Events too old to be news are left out, and
    /// so are events of deleted groups and changes of entries deleted
    /// since, other than their deletion.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails; the changes then come
    /// with the next call.
    async fn take(&self) -> Result<Vec<NotificationEvent>, RepositoryError>;
}
