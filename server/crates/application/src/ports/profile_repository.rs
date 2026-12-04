//! Port: changing a user's own profile (ADR 0004).

use async_trait::async_trait;
use domain::{Currency, Name, User, UserId};

use crate::ports::RepositoryError;

/// The changes; fields left `None` stay as they are.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ProfileUpdate {
    pub display_name: Option<Name>,
    pub default_currency: Option<Currency>,
}

impl ProfileUpdate {
    /// Whether applying the update to `user` would change nothing.
    #[must_use]
    pub fn changes_nothing_of(&self, user: &User) -> bool {
        self.display_name
            .as_ref()
            .is_none_or(|name| name.as_str() == user.display_name)
            && self
                .default_currency
                .is_none_or(|currency| currency == user.default_currency)
    }
}

#[async_trait]
pub trait ProfileRepository: Send + Sync {
    /// Applies `update` to the user's profile and returns the user as
    /// stored; `None` if there is no such user.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn update(
        &self,
        user: UserId,
        update: &ProfileUpdate,
    ) -> Result<Option<User>, RepositoryError>;
}
