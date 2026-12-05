//! Users: people with an account at the identity provider (ADR 0002).

use std::fmt;

use uuid::Uuid;

use crate::currency::Currency;

/// Identifies a user. Created by the database on first login.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct UserId(Uuid);

impl UserId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for UserId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for UserId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// A Schplitt account. The e-mail comes from the identity provider; name,
/// locale and default currency are the user's own settings, the name and
/// locale taken from the provider when the account is created.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct User {
    pub id: UserId,
    pub display_name: String,
    /// Only a verified address, if the provider has one.
    pub email: Option<String>,
    /// BCP 47 language tag such as `de` or `en-GB`.
    pub locale: String,
    pub default_currency: Currency,
    /// Whether an admin approved the account, or it needed no approval
    /// (ADR 0004). Admins may use Schplitt without it.
    pub approved: bool,
}
