//! What expenses and payments share: amounts, exchange rates into the
//! group's base currency and notes (ADR 0003, ADR 0005).

use chrono::NaiveDate;
use rust_decimal::Decimal;
use unicode_normalization::UnicodeNormalization;

use crate::currency::Currency;
use crate::exchange_rate::{ExchangeError, ExchangeRate};
use crate::expense::PayersError;
use crate::money::{Money, MoneyError};
use crate::name::{NameError, is_invisible};
use crate::split::SplitError;

/// Longest note the database accepts, in characters.
pub const MAX_NOTE_CHARS: usize = 2000;

/// Largest amount of an expense or payment, in minor units, both as
/// entered and converted into the base currency: 10¹² (ten billion
/// euros). JSON clients such as browsers read integers exactly only up
/// to 2⁵³, and sums of many entries must stay below that too.
pub const MAX_AMOUNT: i64 = 1_000_000_000_000;

/// A free text of up to [`MAX_NOTE_CHARS`] characters. Unlike names it
/// may span several lines.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Note(String);

impl Note {
    /// Trims the input, composes it to Unicode NFC, turns `\r\n` into
    /// `\n` and checks it. A note with nothing left is no note.
    ///
    /// # Errors
    ///
    /// [`NameError::TooLong`] or [`NameError::InvisibleCharacters`]; line
    /// breaks and tabs are allowed.
    pub fn parse(input: &str) -> Result<Option<Self>, NameError> {
        let note: String = input.trim().replace("\r\n", "\n").nfc().collect();
        if note.is_empty() {
            return Ok(None);
        }
        if note.chars().count() > MAX_NOTE_CHARS {
            return Err(NameError::TooLong {
                max: MAX_NOTE_CHARS,
            });
        }
        if note
            .chars()
            .any(|c| c != '\n' && c != '\t' && is_invisible(c))
        {
            return Err(NameError::InvisibleCharacters);
        }
        Ok(Some(Self(note)))
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

/// Where an exchange rate came from.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum RateSource {
    /// The European Central Bank's reference rate of the day.
    Ecb,
    /// Entered by a member.
    Manual,
}

/// The exchange rate of an entry in a foreign currency, kept with it: how
/// many units of the group's base currency one unit of the entry's
/// currency is worth.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct RateSnapshot {
    pub value: Decimal,
    pub source: RateSource,
}

impl RateSnapshot {
    /// The rate to store when an entry in `currency` on `day` changes,
    /// given the rate a client sent and the entry's `previous` rate,
    /// currency and day. An unchanged value in an unchanged currency keeps
    /// its source, so an ECB rate that a client sends back is not taken
    /// for one entered by hand. An unchanged ECB rate for another day is
    /// dropped (`None`): it was the old day's, and the new day's ECB rate
    /// should replace it (ADR 0003).
    #[must_use]
    pub fn keeping_source(
        self,
        currency: Currency,
        day: NaiveDate,
        previous: Option<(Self, Currency, NaiveDate)>,
    ) -> Option<Self> {
        match previous {
            Some((previous, previous_currency, previous_day))
                if previous.value == self.value && previous_currency == currency =>
            {
                if previous.source == RateSource::Ecb && previous_day != day {
                    None
                } else {
                    Some(Self {
                        source: previous.source,
                        ..self
                    })
                }
            }
            _ => Some(self),
        }
    }
}

/// Why an expense or payment is not valid.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum EntryError {
    #[error("the amount must be positive and at most {MAX_AMOUNT} minor units")]
    InvalidAmount,
    #[error("an entry in a foreign currency needs an exchange rate")]
    RateRequired,
    #[error("an entry in the base currency takes no exchange rate")]
    RateNotAllowed,
    #[error(transparent)]
    InvalidRate(ExchangeError),
    /// Expenses only.
    #[error(transparent)]
    InvalidSplit(SplitError),
    /// Expenses only.
    #[error(transparent)]
    InvalidPayers(PayersError),
    /// Payments only.
    #[error("a member cannot pay themselves")]
    SameMember,
}

/// Checks the amount and the rate, and returns the rate into `base` if
/// the amount is in another currency.
pub(crate) fn conversion(
    amount: Money,
    rate: Option<RateSnapshot>,
    base: Currency,
) -> Result<Option<ExchangeRate>, EntryError> {
    if !amount.is_positive() || amount.minor() > MAX_AMOUNT {
        return Err(EntryError::InvalidAmount);
    }
    match (rate, amount.currency() == base) {
        (None, true) => Ok(None),
        (Some(_), true) => Err(EntryError::RateNotAllowed),
        (None, false) => Err(EntryError::RateRequired),
        (Some(rate), false) => ExchangeRate::new(amount.currency(), base, rate.value)
            .map(Some)
            .map_err(EntryError::InvalidRate),
    }
}

/// Fails unless a converted amount stays within [`MAX_AMOUNT`]; it may
/// round to zero.
pub(crate) const fn check_base(amount: Money) -> Result<Money, EntryError> {
    if amount.minor() > MAX_AMOUNT {
        Err(EntryError::InvalidAmount)
    } else {
        Ok(amount)
    }
}

/// A conversion overflowed: the amount was far too large for the rate.
pub(crate) const fn too_large(_: MoneyError) -> EntryError {
    EntryError::InvalidAmount
}

#[cfg(test)]
mod tests;
