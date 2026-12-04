//! A group's expenses and payments in one list, and the filters members
//! narrow it with (ADR 0006).

use chrono::NaiveDate;
use unicode_normalization::UnicodeNormalization;
use uuid::Uuid;

use crate::category::CategoryId;
use crate::expense::Expense;
use crate::member::MemberId;
use crate::payment::Payment;
use crate::statistics::{CategoryFilter, Period};

/// Longest search text, in characters.
pub const MAX_SEARCH_CHARS: usize = 100;

/// An expense or a payment.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Entry {
    Expense(Expense),
    Payment(Payment),
}

impl Entry {
    /// The day the money was spent or paid.
    #[must_use]
    pub const fn date(&self) -> NaiveDate {
        match self {
            Self::Expense(expense) => expense.details.spent_on,
            Self::Payment(payment) => payment.details.paid_on,
        }
    }

    /// The expense's or payment's ID. Both are `UUIDv7`s from the same
    /// space, so they order the entries of a day.
    #[must_use]
    pub const fn id(&self) -> Uuid {
        match self {
            Self::Expense(expense) => expense.id.as_uuid(),
            Self::Payment(payment) => payment.id.as_uuid(),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
#[error("a search text has at most {MAX_SEARCH_CHARS} characters")]
pub struct SearchTooLong;

/// Text an entry's title or note must contain, ignoring case.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SearchText(String);

impl SearchText {
    /// Trims the input and composes it to Unicode NFC, as titles and
    /// notes are stored. Nothing left means no search.
    ///
    /// # Errors
    ///
    /// [`SearchTooLong`] beyond [`MAX_SEARCH_CHARS`] characters.
    pub fn parse(input: &str) -> Result<Option<Self>, SearchTooLong> {
        let text: String = input.trim().nfc().collect();
        if text.is_empty() {
            return Ok(None);
        }
        if text.chars().count() > MAX_SEARCH_CHARS {
            return Err(SearchTooLong);
        }
        Ok(Some(Self(text)))
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    /// Whether `haystack` contains the text, ignoring case.
    #[must_use]
    pub fn found_in(&self, haystack: &str) -> bool {
        haystack.to_lowercase().contains(&self.0.to_lowercase())
    }
}

/// Which entries a list shows. All conditions must hold.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct EntryFilter {
    pub period: Period,
    /// Any choice other than [`CategoryFilter::All`] leaves payments out,
    /// as they have no category.
    pub category: CategoryFilter,
    /// Expenses this member paid or shares in, payments they sent or
    /// received.
    pub member: Option<MemberId>,
    /// In an expense's title or note, or a payment's note.
    pub text: Option<SearchText>,
}

impl EntryFilter {
    #[must_use]
    pub fn matches(&self, entry: &Entry) -> bool {
        if !self.period.contains(entry.date()) {
            return false;
        }
        match entry {
            Entry::Expense(expense) => self.matches_expense(expense),
            Entry::Payment(payment) => self.matches_payment(payment),
        }
    }

    fn matches_expense(&self, expense: &Expense) -> bool {
        let details = &expense.details;
        self.category.matches(details.category)
            && self
                .member
                .is_none_or(|member| details.members().contains(&member))
            && self.text.as_ref().is_none_or(|text| {
                text.found_in(details.title.as_str())
                    || details
                        .note
                        .as_ref()
                        .is_some_and(|note| text.found_in(note.as_str()))
            })
    }

    fn matches_payment(&self, payment: &Payment) -> bool {
        let details = &payment.details;
        self.category == CategoryFilter::All
            && self
                .member
                .is_none_or(|member| details.from == member || details.to == member)
            && self.text.as_ref().is_none_or(|text| {
                details
                    .note
                    .as_ref()
                    .is_some_and(|note| text.found_in(note.as_str()))
            })
    }

    /// The category to match, or `None` for all; with `uncategorized`,
    /// only entries without one. For storage queries.
    #[must_use]
    pub const fn category_parts(&self) -> (bool, Option<CategoryId>) {
        match self.category {
            CategoryFilter::All => (false, None),
            CategoryFilter::Uncategorized => (true, None),
            CategoryFilter::Only(category) => (false, Some(category)),
        }
    }
}

#[cfg(test)]
mod tests;
