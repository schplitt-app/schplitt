//! Categories of expenses (ADR 0005). Each belongs to a group; a new group
//! starts with those the server's host predefined, as ordinary categories.

use std::fmt;

use uuid::Uuid;

use crate::member::MemberId;
use crate::name::{Name, NameError};

/// Longest category name the database accepts, in characters. Categories
/// are short labels in lists and charts.
pub const MAX_CATEGORY_NAME_CHARS: usize = 50;

/// Identifies a category: a UUID version 7. Servers before 0.1.0-rc.15 had
/// twelve built-in categories with fixed IDs shared by all groups; those
/// rows remain only for older clients and the activity log.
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
    /// A built-in category of servers before 0.1.0-rc.15, by its key such
    /// as `groceries`. Groups no longer list them; older activities and
    /// older clients still name them.
    BuiltIn { key: String },
    /// A category of the group, with a name and an icon, if it has one.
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

/// A category the server's host predefines for new groups (ADR 0005), with
/// its name per language. Its key also takes expenses of older clients
/// that name the built-in category of that key to the group's copy.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CategoryTemplate {
    pub key: String,
    pub icon: Option<CategoryIcon>,
    /// By language code such as `de`; at least one.
    pub names: Vec<(String, CategoryName)>,
}

/// The categories a new group starts with, in their order.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct CategoryTemplates(Vec<CategoryTemplate>);

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum CategoryTemplateError {
    #[error("the key {0:?} is not 1 to 50 lowercase letters, digits and underscores")]
    InvalidKey(String),
    #[error("the key {0:?} appears twice")]
    DuplicateKey(String),
    #[error("the category {0:?} has no name")]
    NoName(String),
    #[error("there are more than {MAX_CATEGORY_TEMPLATES} categories")]
    TooMany,
}

/// Most categories a new group starts with.
pub const MAX_CATEGORY_TEMPLATES: usize = 100;

impl CategoryTemplates {
    /// # Errors
    ///
    /// [`CategoryTemplateError`] if a key is invalid or taken twice, a
    /// category has no name, or there are too many.
    pub fn new(templates: Vec<CategoryTemplate>) -> Result<Self, CategoryTemplateError> {
        if templates.len() > MAX_CATEGORY_TEMPLATES {
            return Err(CategoryTemplateError::TooMany);
        }
        let mut keys = std::collections::HashSet::new();
        for template in &templates {
            let mut chars = template.key.chars();
            let valid = template.key.len() <= 50
                && chars.next().is_some_and(|c| c.is_ascii_lowercase())
                && chars.all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_');
            if !valid {
                return Err(CategoryTemplateError::InvalidKey(template.key.clone()));
            }
            if !keys.insert(template.key.as_str()) {
                return Err(CategoryTemplateError::DuplicateKey(template.key.clone()));
            }
            if template.names.is_empty() {
                return Err(CategoryTemplateError::NoName(template.key.clone()));
            }
        }
        Ok(Self(templates))
    }

    #[must_use]
    pub fn all(&self) -> &[CategoryTemplate] {
        &self.0
    }

    /// The categories for a group whose creator uses `locale`, such as
    /// `de-AT`: each in that language, else in English, else in its first.
    /// A name that comes twice, ignoring case, is left out the second
    /// time, as a group's names differ.
    #[must_use]
    pub fn for_locale(&self, locale: &str) -> Vec<(&CategoryTemplate, CategoryName)> {
        let language = locale
            .split(['-', '_'])
            .next()
            .unwrap_or_default()
            .to_ascii_lowercase();
        let mut taken = std::collections::HashSet::new();
        self.0
            .iter()
            .filter_map(|template| {
                let name = ["", "en"]
                    .iter()
                    .find_map(|fallback| {
                        let wanted = if fallback.is_empty() {
                            language.as_str()
                        } else {
                            fallback
                        };
                        template
                            .names
                            .iter()
                            .find(|(code, _)| code == wanted)
                            .map(|(_, name)| name)
                    })
                    .unwrap_or(&template.names[0].1);
                taken
                    .insert(name.as_str().to_lowercase())
                    .then(|| (template, name.clone()))
            })
            .collect()
    }
}

#[cfg(test)]
mod tests;
