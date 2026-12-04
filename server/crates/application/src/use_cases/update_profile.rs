//! Use case: users change their own name or default currency (ADR 0004).

use std::sync::Arc;

use domain::User;

use crate::ports::{ProfileRepository, ProfileUpdate, RepositoryError};

pub struct UpdateProfile {
    profiles: Arc<dyn ProfileRepository>,
}

impl UpdateProfile {
    #[must_use]
    pub fn new(profiles: Arc<dyn ProfileRepository>) -> Self {
        Self { profiles }
    }

    /// Changes the profile of `user`, the signed-in user, and returns it.
    /// Writes nothing if nothing changes.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails or the user is gone.
    pub async fn execute(
        &self,
        user: User,
        update: ProfileUpdate,
    ) -> Result<User, RepositoryError> {
        if update.changes_nothing_of(&user) {
            return Ok(user);
        }
        self.profiles
            .update(user.id, &update)
            .await?
            .ok_or_else(|| RepositoryError("user missing while changing the profile".into()))
    }
}

#[cfg(test)]
mod tests;
