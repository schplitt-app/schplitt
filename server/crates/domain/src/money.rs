//! Monetary amounts as integer minor units plus currency (ADR 0003).

use std::fmt;

use crate::currency::Currency;

/// An amount in the minor unit of its currency, e.g. 1234 EUR = 12.34 €.
///
/// Arithmetic is checked: it never wraps and never mixes currencies.
/// Comparing amounts of different currencies is meaningless, so `Money` is
/// deliberately not `Ord`; compare [`Money::minor`] after checking the currency.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Money {
    minor: i64,
    currency: Currency,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum MoneyError {
    #[error("cannot combine amounts in {left} and {right}")]
    CurrencyMismatch { left: Currency, right: Currency },
    #[error("amount out of range")]
    Overflow,
}

/// A decimal amount that [`Money::parse_decimal`] cannot read.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum ParseMoneyError {
    #[error("not a plain decimal number such as 42.50")]
    Invalid,
    #[error("more decimals than the currency has")]
    TooManyDecimals,
    #[error("amount out of range")]
    Overflow,
}

impl Money {
    #[must_use]
    pub const fn new(minor: i64, currency: Currency) -> Self {
        Self { minor, currency }
    }

    #[must_use]
    pub const fn zero(currency: Currency) -> Self {
        Self::new(0, currency)
    }

    /// The amount in minor units (cents for EUR).
    #[must_use]
    pub const fn minor(self) -> i64 {
        self.minor
    }

    #[must_use]
    pub const fn currency(self) -> Currency {
        self.currency
    }

    #[must_use]
    pub const fn is_zero(self) -> bool {
        self.minor == 0
    }

    #[must_use]
    pub const fn is_positive(self) -> bool {
        self.minor > 0
    }

    #[must_use]
    pub const fn is_negative(self) -> bool {
        self.minor < 0
    }

    /// # Errors
    ///
    /// [`MoneyError::CurrencyMismatch`] for different currencies,
    /// [`MoneyError::Overflow`] if the result does not fit into `i64`.
    pub fn checked_add(self, other: Self) -> Result<Self, MoneyError> {
        other.ensure_currency(self.currency)?;
        self.minor
            .checked_add(other.minor)
            .map(|minor| Self::new(minor, self.currency))
            .ok_or(MoneyError::Overflow)
    }

    /// # Errors
    ///
    /// [`MoneyError::CurrencyMismatch`] for different currencies,
    /// [`MoneyError::Overflow`] if the result does not fit into `i64`.
    pub fn checked_sub(self, other: Self) -> Result<Self, MoneyError> {
        other.ensure_currency(self.currency)?;
        self.minor
            .checked_sub(other.minor)
            .map(|minor| Self::new(minor, self.currency))
            .ok_or(MoneyError::Overflow)
    }

    /// # Errors
    ///
    /// [`MoneyError::Overflow`] for `i64::MIN`, which has no positive counterpart.
    pub fn checked_neg(self) -> Result<Self, MoneyError> {
        self.minor
            .checked_neg()
            .map(|minor| Self::new(minor, self.currency))
            .ok_or(MoneyError::Overflow)
    }

    /// Adds up `amounts`; an empty iterator yields zero in `currency`.
    ///
    /// # Errors
    ///
    /// Same as [`Money::checked_add`].
    pub fn sum(
        currency: Currency,
        amounts: impl IntoIterator<Item = Self>,
    ) -> Result<Self, MoneyError> {
        amounts
            .into_iter()
            .try_fold(Self::zero(currency), Self::checked_add)
    }

    /// Reads a non-negative amount in the major unit, such as `42.5` or
    /// `42.50` EUR (4250 cents) or `500` JPY, exactly and without floats.
    /// The separator is a dot; signs, exponents, spaces and thousands
    /// separators are refused, so `1,000` cannot be misread.
    ///
    /// # Errors
    ///
    /// [`ParseMoneyError::Invalid`] for anything else,
    /// [`ParseMoneyError::TooManyDecimals`] beyond the currency's minor
    /// units, [`ParseMoneyError::Overflow`] if it does not fit into `i64`.
    pub fn parse_decimal(input: &str, currency: Currency) -> Result<Self, ParseMoneyError> {
        parse_fixed_point(input, currency.minor_units()).map(|minor| Self::new(minor, currency))
    }

    /// # Errors
    ///
    /// [`MoneyError::CurrencyMismatch`] with `left` = `expected` and
    /// `right` = the amount's currency if they differ.
    pub fn ensure_currency(self, expected: Currency) -> Result<(), MoneyError> {
        if self.currency == expected {
            Ok(())
        } else {
            Err(MoneyError::CurrencyMismatch {
                left: expected,
                right: self.currency,
            })
        }
    }
}

/// A non-negative decimal number with at most `decimals` decimals, scaled
/// to an integer: `33.33` with 2 decimals is 3333. The rules are those of
/// [`Money::parse_decimal`].
///
/// # Errors
///
/// As [`Money::parse_decimal`].
pub fn parse_fixed_point(input: &str, decimals: u8) -> Result<i64, ParseMoneyError> {
    let (whole, fraction) = input.split_once('.').unwrap_or((input, ""));
    let digits = |part: &str| part.bytes().all(|byte| byte.is_ascii_digit());
    if whole.is_empty() || !digits(whole) || !digits(fraction) || input.ends_with('.') {
        return Err(ParseMoneyError::Invalid);
    }
    let decimals = usize::from(decimals);
    if fraction.len() > decimals {
        return Err(ParseMoneyError::TooManyDecimals);
    }
    format!("{whole}{fraction:0<decimals$}")
        .parse::<i64>()
        .map_err(|_| ParseMoneyError::Overflow)
}

/// Plain, locale-independent form for logs and tests, e.g. `-12.34 EUR`.
/// Clients format amounts for humans themselves.
impl fmt::Display for Money {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let sign = if self.minor < 0 { "-" } else { "" };
        let abs = self.minor.unsigned_abs();
        let decimals = self.currency.minor_units();
        if decimals == 0 {
            return write!(f, "{sign}{abs} {}", self.currency);
        }
        let scale = 10_u64.pow(u32::from(decimals));
        write!(
            f,
            "{sign}{}.{:0width$} {}",
            abs / scale,
            abs % scale,
            self.currency,
            width = usize::from(decimals)
        )
    }
}

#[cfg(test)]
mod tests;
