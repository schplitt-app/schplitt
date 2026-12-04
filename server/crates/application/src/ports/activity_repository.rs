//! Port: a group's activity log (ADR 0006).

use async_trait::async_trait;
use domain::{Activity, Category, GroupId, MemberId};

use crate::ports::RepositoryError;

/// A member an activity names, with their current name; also members who
/// left or were removed, which the group's own list no longer returns.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NamedMember {
    pub id: MemberId,
    pub name: String,
    pub removed: bool,
}

/// Some of a group's activities, newest first, with the members and
/// categories they name, deleted categories included.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct ActivityPage {
    pub items: Vec<Activity>,
    /// Pass it as `before` for the next page; `None` on the last one.
    pub next: Option<i64>,
    pub members: Vec<NamedMember>,
    pub categories: Vec<Category>,
}

#[async_trait]
pub trait ActivityRepository: Send + Sync {
    /// Up to `limit` visible activities of the group, newest first, with
    /// IDs below `before` if given; each with the snapshot before it.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list(
        &self,
        group: GroupId,
        before: Option<i64>,
        limit: usize,
    ) -> Result<ActivityPage, RepositoryError>;
}
