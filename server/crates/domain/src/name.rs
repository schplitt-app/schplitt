//! Names that people type and other members see: group names and the
//! names of placeholder members.

use std::fmt;

use unicode_normalization::UnicodeNormalization;

/// Longest name the database accepts, in characters.
pub const MAX_NAME_CHARS: usize = 100;

/// A name of 1 to [`MAX_NAME_CHARS`] characters without surrounding
/// whitespace and without characters that are not shown (see
/// [`is_invisible`]). Those could make a name look blank or like another
/// one, or reorder the text around it.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Name(String);

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum NameError {
    #[error("the name is empty")]
    Empty,
    #[error("the name is longer than {max} characters")]
    TooLong { max: usize },
    #[error("the name contains characters that are not shown")]
    InvisibleCharacters,
}

impl Name {
    /// Trims the input, composes it to Unicode NFC, so names that look
    /// the same are stored the same, and checks it.
    ///
    /// # Errors
    ///
    /// [`NameError`] if nothing is left, the name is too long or it
    /// contains characters that are not shown.
    pub fn parse(input: &str) -> Result<Self, NameError> {
        Self::parse_at_most(input, MAX_NAME_CHARS)
    }

    /// Like [`Name::parse`], for names that must be shorter, such as
    /// category names.
    pub(crate) fn parse_at_most(input: &str, max: usize) -> Result<Self, NameError> {
        let name: String = input.trim().nfc().collect();
        if name.is_empty() {
            return Err(NameError::Empty);
        }
        if name.chars().count() > max {
            return Err(NameError::TooLong { max });
        }
        if name.chars().any(is_invisible) {
            return Err(NameError::InvisibleCharacters);
        }
        Ok(Self(name))
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    #[must_use]
    pub fn into_string(self) -> String {
        self.0
    }
}

/// Control characters, line and paragraph separators, and the Unicode
/// format characters that are not shown: bidirectional marks, embeddings,
/// overrides and isolates, zero-width spaces, word joiners, invisible
/// operators, the byte order mark, soft hyphens and interlinear
/// annotations. The zero-width joiner and non-joiner (U+200C, U+200D) stay
/// allowed: emoji sequences and scripts such as Persian need them. Tag
/// characters stay too, because subdivision flags such as England's use
/// them.
#[must_use]
pub fn is_invisible(c: char) -> bool {
    c.is_control()
        || matches!(
            c,
            '\u{00AD}'
                | '\u{061C}'
                | '\u{180E}'
                | '\u{200B}'
                | '\u{200E}'..='\u{200F}'
                | '\u{2028}'..='\u{202E}'
                | '\u{2060}'..='\u{206F}'
                | '\u{FEFF}'
                | '\u{FFF9}'..='\u{FFFB}'
        )
}

impl fmt::Display for Name {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

#[cfg(test)]
mod tests;
