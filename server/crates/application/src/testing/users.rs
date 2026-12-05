//! Users for tests.

use domain::{Currency, User, UserId};
use uuid::Uuid;

/// A user whose ID is `n`.
///
/// # Panics
///
/// Never; EUR is a known currency.
#[must_use]
pub fn user(n: u128, name: &str) -> User {
    User {
        id: UserId::from_uuid(Uuid::from_u128(n)),
        display_name: name.to_owned(),
        email: None,
        locale: "en".to_owned(),
        default_currency: Currency::from_code("EUR").unwrap(),
        approved: true,
    }
}
