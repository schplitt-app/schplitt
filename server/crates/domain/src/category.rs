//! Categories of expenses (ADR 0005): built-in ones that every group has,
//! and those a group adds itself.

use std::fmt;

use uuid::Uuid;

use crate::member::MemberId;
use crate::name::{Name, NameError};

/// Longest category name the database accepts, in characters. Categories
/// are short labels in lists and charts.
pub const MAX_CATEGORY_NAME_CHARS: usize = 50;

/// Identifies a category. Built-in categories have fixed IDs, so every
/// server and every offline client agrees on them; the others are UUID
/// version 7.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CategoryId(Uuid);

impl CategoryId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl From<Uuid> for CategoryId {
    fn from(id: Uuid) -> Self {
        Self(id)
    }
}

impl fmt::Display for CategoryId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// The icon of a group's own category: a key such as `fuel` of 1 to 30
/// lowercase letters, digits and underscores, starting with a letter.
/// Clients map the keys they know (`api/category-icons.json`) to their
/// icon sets and show others as a tag, so newer ones can add icons.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct CategoryIcon(String);

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
#[error("an icon is a key of 1 to 30 lowercase letters, digits and underscores")]
pub struct CategoryIconError;

impl CategoryIcon {
    /// # Errors
    ///
    /// [`CategoryIconError`] if `key` does not have that form.
    pub fn parse(key: &str) -> Result<Self, CategoryIconError> {
        let mut chars = key.chars();
        let valid = key.len() <= 30
            && chars.next().is_some_and(|c| c.is_ascii_lowercase())
            && chars.all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_');
        if valid {
            Ok(Self(key.to_owned()))
        } else {
            Err(CategoryIconError)
        }
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

/// The name of a group's own category: a [`Name`] of at most
/// [`MAX_CATEGORY_NAME_CHARS`] characters.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct CategoryName(Name);

impl CategoryName {
    /// Trims the input and checks it like [`Name::parse`].
    ///
    /// # Errors
    ///
    /// [`NameError`] if nothing is left, the name is too long or it
    /// contains characters that are not shown.
    pub fn parse(input: &str) -> Result<Self, NameError> {
        Name::parse_at_most(input, MAX_CATEGORY_NAME_CHARS).map(Self)
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        self.0.as_str()
    }

    #[must_use]
    pub fn into_string(self) -> String {
        self.0.into_string()
    }
}

impl fmt::Display for CategoryName {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CategoryKind {
    /// Every group has it until the group deletes it. Its key, such as `groceries`, never changes;
    /// clients show it in the user's language. Nobody can rename it.
    BuiltIn { key: String },
    /// Added by a member of the group, with a name in their language and
    /// an icon, if they chose one.
    Custom {
        name: CategoryName,
        icon: Option<CategoryIcon>,
    },
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Category {
    pub id: CategoryId,
    pub kind: CategoryKind,
    /// The member who added a group's own category; `None` for built-in
    /// ones and once the creator's account is deleted.
    pub created_by: Option<MemberId>,
    /// See [`Group::version`](crate::Group::version).
    pub version: i64,
}

impl Category {
    #[must_use]
    pub const fn is_built_in(&self) -> bool {
        matches!(self.kind, CategoryKind::BuiltIn { .. })
    }
}

#[cfg(test)]
mod tests;
