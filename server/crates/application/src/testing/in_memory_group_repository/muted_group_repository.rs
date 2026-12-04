//! The muted groups of [`InMemoryGroupRepository`].

use async_trait::async_trait;
use domain::{GroupId, MemberId};

use super::InMemoryGroupRepository;
use crate::ports::{MutedGroupRepository, RepositoryError};

#[async_trait]
impl MutedGroupRepository for InMemoryGroupRepository {
    async fn is_muted(&self, group: GroupId, member: MemberId) -> Result<bool, RepositoryError> {
        self.check()?;
        let state = self.state.lock().unwrap();
        Ok(state.muted.contains(&(group, member)))
    }

    async fn set_muted(
        &self,
        group: GroupId,
        member: MemberId,
        muted: bool,
    ) -> Result<(), RepositoryError> {
        self.check()?;
        let mut state = self.state.lock().unwrap();
        state.muted.retain(|&entry| entry != (group, member));
        if muted {
            state.muted.push((group, member));
        }
        Ok(())
    }
}
