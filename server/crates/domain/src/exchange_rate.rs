//! Converting expenses into the group's base currency (ADR 0003).
//!
//! The rate is either an ECB reference rate or entered by hand; the domain
//! does not care where it came from. Amounts are rounded half away from zero
//! (commercial rounding). Shares are not converted one by one: the total is
//! converted once and then split in the proportions of the original shares,
//! so the converted shares always add up to the converted total.

use std::fmt;
use std::str::FromStr;

use rust_decimal::Decimal;

use crate::currency::Currency;
use crate::member::MemberId;
use crate::money::{Money, MoneyError};
use crate::split::{Share, SplitError, largest_remainder, validate_shares};

/// Most decimal places a rate may have; matches `NUMERIC(20, 10)`.
pub const MAX_RATE_DECIMALS: u32 = 10;

/// How many units of `to` one unit of `from` is worth, e.g. 1 USD = 0.9234 EUR.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ExchangeRate {
    from: Currency,
    to: Currency,
    rate: Decimal,
}

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum ExchangeError {
    #[error("an exchange rate is written as digits with an optional decimal point")]
    Malformed,
    #[error("an exchange rate needs two different currencies")]
    SameCurrency,
    #[error("an exchange rate must be positive")]
    NonPositiveRate,
    #[error("an exchange rate allows at most 10 decimal places")]
    TooManyDecimals,
    #[error("an exchange rate must be below 10000000000")]
    RateTooLarge,
    #[error(transparent)]
    Money(#[from] MoneyError),
    #[error(transparent)]
    Split(#[from] SplitError),
}

impl ExchangeRate {
    /// # Errors
    ///
    /// The currencies must differ and the rate must be positive, below 10¹⁰
    /// and have at most [`MAX_RATE_DECIMALS`] decimal places (trailing zeros
    /// do not count).
    pub fn new(from: Currency, to: Currency, rate: Decimal) -> Result<Self, ExchangeError> {
        if from == to {
            return Err(ExchangeError::SameCurrency);
        }
        if rate <= Decimal::ZERO {
            return Err(ExchangeError::NonPositiveRate);
        }
        let rate = rate.normalize();
        if rate.scale() > MAX_RATE_DECIMALS {
            return Err(ExchangeError::TooManyDecimals);
        }
        if rate >= Decimal::from(10_000_000_000_i64) {
            return Err(ExchangeError::RateTooLarge);
        }
        Ok(Self { from, to, rate })
    }

    #[must_use]
    pub const fn from(self) -> Currency {
        self.from
    }

    #[must_use]
    pub const fn to(self) -> Currency {
        self.to
    }

    #[must_use]
    pub const fn rate(self) -> Decimal {
        self.rate
    }

    /// Converts an amount from `from` into `to`, rounding half away from zero.
    ///
    /// # Errors
    ///
    /// [`MoneyError::CurrencyMismatch`] if `amount` is not in `from`,
    /// [`MoneyError::Overflow`] if the result does not fit into `i64`.
    pub fn convert(self, amount: Money) -> Result<Money, MoneyError> {
        amount.ensure_currency(self.from)?;
        // amount · rate · 10^to_decimals / 10^from_decimals, with
        // rate = mantissa / 10^scale, computed exactly in integers.
        let numerator = i128::from(amount.minor())
            .checked_mul(self.rate.mantissa())
            .and_then(|n| n.checked_mul(pow10(self.to.minor_units().into())))
            .ok_or(MoneyError::Overflow)?;
        let denominator = pow10(self.rate.scale() + u32::from(self.from.minor_units()));
        let minor = i64::try_from(divide_rounding_half_away(numerator, denominator))
            .map_err(|_| MoneyError::Overflow)?;
        Ok(Money::new(minor, self.to))
    }

    /// Converts the shares of an expense. The sum of the shares is converted
    /// once and split in the proportions of the original shares, so the
    /// result adds up to `convert(sum)`. Shares come back in input order.
    ///
    /// # Errors
    ///
    /// There must be at least one share; shares must be in `from`, not
    /// negative and belong to different members (zero shares are fine);
    /// see also [`ExchangeRate::convert`].
    pub fn convert_shares(self, shares: &[Share]) -> Result<Vec<Share>, ExchangeError> {
        let total = Money::sum(self.from, shares.iter().map(|share| share.amount))?;
        let weights: Vec<(MemberId, i64)> = shares
            .iter()
            .map(|share| (share.member, share.amount.minor()))
            .collect();
        validate_shares(&weights)?;

        let converted = self.convert(total)?;
        Ok(weights
            .iter()
            .zip(largest_remainder(converted.minor(), &weights))
            .map(|(&(member, _), minor)| Share {
                member,
                amount: Money::new(minor, self.to),
            })
            .collect())
    }
}

/// Reads a rate written as digits with an optional decimal point, such as
/// `0.9234`: no sign, exponent, spaces or separators, so every client
/// writes it the same way. Checks the limits of [`ExchangeRate::new`] on
/// the text first, so a long input is refused instead of rounded.
///
/// # Errors
///
/// [`ExchangeError::Malformed`], [`ExchangeError::TooManyDecimals`],
/// [`ExchangeError::RateTooLarge`] or [`ExchangeError::NonPositiveRate`].
pub fn parse_rate(input: &str) -> Result<Decimal, ExchangeError> {
    let digits = |part: &str| !part.is_empty() && part.bytes().all(|b| b.is_ascii_digit());
    let (whole, fraction) = input.split_once('.').unwrap_or((input, "0"));
    if !digits(whole) || !digits(fraction) {
        return Err(ExchangeError::Malformed);
    }
    if fraction.trim_end_matches('0').len() > MAX_RATE_DECIMALS as usize {
        return Err(ExchangeError::TooManyDecimals);
    }
    if whole.trim_start_matches('0').len() > 10 {
        return Err(ExchangeError::RateTooLarge);
    }
    let rate = Decimal::from_str(input).map_err(|_| ExchangeError::Malformed)?;
    if rate.is_zero() {
        return Err(ExchangeError::NonPositiveRate);
    }
    Ok(rate.normalize())
}

impl fmt::Display for ExchangeRate {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "1 {} = {} {}", self.from, self.rate, self.to)
    }
}

/// 10^exponent; exponents stay far below 38, the limit of `i128`.
fn pow10(exponent: u32) -> i128 {
    10_i128.pow(exponent)
}

fn divide_rounding_half_away(numerator: i128, denominator: i128) -> i128 {
    let quotient = numerator / denominator;
    let remainder = numerator % denominator;
    if remainder.abs() * 2 >= denominator {
        quotient + numerator.signum()
    } else {
        quotient
    }
}

#[cfg(test)]
mod tests;
