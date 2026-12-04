//! Splitting an expense among group members (ADR 0003).
//!
//! Proportional methods compute exact fractions and hand out the remaining
//! minor units with the largest-remainder method, so the shares always add up
//! to the total. Ties go to the lower [`MemberId`]; the result therefore does
//! not depend on input order and offline clients can reproduce it exactly.

use std::cmp::Reverse;
use std::collections::BTreeSet;

use crate::member::MemberId;
use crate::money::Money;

/// 100 % in basis points, the unit of [`Split::Percent`].
pub const HUNDRED_PERCENT: u32 = 10_000;

/// How an expense is divided. Every participant must carry a positive value
/// and appear only once.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Split {
    /// Everyone pays the same.
    Equal(Vec<MemberId>),
    /// Proportional to integer weights, e.g. 2 for a couple and 1 for a single.
    Shares(Vec<(MemberId, u32)>),
    /// Percent in basis points (33.33 % = 3333); must add up to [`HUNDRED_PERCENT`].
    Percent(Vec<(MemberId, u32)>),
    /// Fixed amounts in minor units of the expense currency; must add up to the total.
    Exact(Vec<(MemberId, i64)>),
}

/// The kind of a [`Split`], without its participants.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum SplitMethod {
    Equal,
    Shares,
    Percent,
    Exact,
}

/// The part of an expense one member owes.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Share {
    pub member: MemberId,
    pub amount: Money,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum SplitError {
    #[error("the total of an expense must be positive")]
    NonPositiveTotal,
    #[error("an expense needs at least one participant")]
    NoParticipants,
    #[error("member {0} appears more than once")]
    DuplicateMember(MemberId),
    #[error("member {0} needs a positive value")]
    NonPositiveValue(MemberId),
    #[error("member {0} needs a value")]
    MissingValue(MemberId),
    #[error("member {0} takes no value in an equal split")]
    UnexpectedValue(MemberId),
    #[error("the value of member {0} is too large")]
    ValueTooLarge(MemberId),
    #[error("member {0} has a negative share")]
    NegativeShare(MemberId),
    #[error("percentages add up to {0} basis points instead of 10000")]
    PercentSum(u64),
    #[error("fixed amounts add up to {actual} instead of {expected} minor units")]
    ExactSum { expected: i64, actual: i128 },
}

impl Split {
    /// Builds a split from what was entered per participant: no value
    /// for [`SplitMethod::Equal`], otherwise a weight, basis points or an
    /// amount in minor units. Values are only checked to fit; see
    /// [`Split::apply`] for the rest.
    ///
    /// # Errors
    ///
    /// [`SplitError::UnexpectedValue`], [`SplitError::MissingValue`],
    /// [`SplitError::NonPositiveValue`] for a weight or percentage below
    /// one, [`SplitError::ValueTooLarge`] for one beyond `u32`.
    pub fn from_values(
        method: SplitMethod,
        values: impl IntoIterator<Item = (MemberId, Option<i64>)>,
    ) -> Result<Self, SplitError> {
        let values = values.into_iter();
        Ok(match method {
            SplitMethod::Equal => Self::Equal(
                values
                    .map(|(member, value)| match value {
                        None => Ok(member),
                        Some(_) => Err(SplitError::UnexpectedValue(member)),
                    })
                    .collect::<Result<_, _>>()?,
            ),
            SplitMethod::Shares => Self::Shares(values.map(weight).collect::<Result<_, _>>()?),
            SplitMethod::Percent => Self::Percent(values.map(weight).collect::<Result<_, _>>()?),
            SplitMethod::Exact => Self::Exact(
                values
                    .map(|(member, value)| Ok((member, required(member, value)?)))
                    .collect::<Result<_, _>>()?,
            ),
        })
    }

    #[must_use]
    pub const fn method(&self) -> SplitMethod {
        match self {
            Self::Equal(_) => SplitMethod::Equal,
            Self::Shares(_) => SplitMethod::Shares,
            Self::Percent(_) => SplitMethod::Percent,
            Self::Exact(_) => SplitMethod::Exact,
        }
    }

    /// What was entered per participant, in input order; the inverse of
    /// [`Split::from_values`].
    #[must_use]
    pub fn values(&self) -> Vec<(MemberId, Option<i64>)> {
        match self {
            Self::Equal(members) => members.iter().map(|&member| (member, None)).collect(),
            Self::Shares(weights) | Self::Percent(weights) => weights
                .iter()
                .map(|&(member, weight)| (member, Some(i64::from(weight))))
                .collect(),
            Self::Exact(amounts) => amounts
                .iter()
                .map(|&(member, amount)| (member, Some(amount)))
                .collect(),
        }
    }

    /// The participants in input order.
    #[must_use]
    pub fn members(&self) -> Vec<MemberId> {
        match self {
            Self::Equal(members) => members.clone(),
            Self::Shares(weights) | Self::Percent(weights) => {
                weights.iter().map(|&(member, _)| member).collect()
            }
            Self::Exact(amounts) => amounts.iter().map(|&(member, _)| member).collect(),
        }
    }

    /// Divides `total` among the participants. Shares come back in input order
    /// and in the currency of `total`, and always add up to `total`.
    ///
    /// # Errors
    ///
    /// See [`SplitError`]: the total must be positive, participants unique
    /// with positive values, and percentages or fixed amounts must add up.
    pub fn apply(&self, total: Money) -> Result<Vec<Share>, SplitError> {
        if !total.is_positive() {
            return Err(SplitError::NonPositiveTotal);
        }
        let weighted: Vec<(MemberId, i64)> = match self {
            Self::Equal(members) => members.iter().map(|&member| (member, 1)).collect(),
            Self::Shares(weights) | Self::Percent(weights) => weights
                .iter()
                .map(|&(member, weight)| (member, i64::from(weight)))
                .collect(),
            Self::Exact(amounts) => amounts.clone(),
        };
        validate_participants(&weighted)?;

        let amounts = match self {
            Self::Equal(_) | Self::Shares(_) => largest_remainder(total.minor(), &weighted),
            Self::Percent(percents) => {
                let sum: u64 = percents.iter().map(|&(_, bp)| u64::from(bp)).sum();
                if sum != u64::from(HUNDRED_PERCENT) {
                    return Err(SplitError::PercentSum(sum));
                }
                largest_remainder(total.minor(), &weighted)
            }
            Self::Exact(_) => {
                let sum: i128 = weighted.iter().map(|&(_, amount)| i128::from(amount)).sum();
                if sum != i128::from(total.minor()) {
                    return Err(SplitError::ExactSum {
                        expected: total.minor(),
                        actual: sum,
                    });
                }
                weighted.iter().map(|&(_, amount)| amount).collect()
            }
        };

        Ok(weighted
            .iter()
            .zip(amounts)
            .map(|(&(member, _), minor)| Share {
                member,
                amount: Money::new(minor, total.currency()),
            })
            .collect())
    }
}

fn required(member: MemberId, value: Option<i64>) -> Result<i64, SplitError> {
    value.ok_or(SplitError::MissingValue(member))
}

/// A weight or percentage: at least one and within `u32`.
fn weight((member, value): (MemberId, Option<i64>)) -> Result<(MemberId, u32), SplitError> {
    let value = required(member, value)?;
    if value < 1 {
        return Err(SplitError::NonPositiveValue(member));
    }
    let weight = u32::try_from(value).map_err(|_| SplitError::ValueTooLarge(member))?;
    Ok((member, weight))
}

/// Checks the input of a split: at least one participant, each once, each
/// with a positive weight, percentage or amount.
pub(crate) fn validate_participants(values: &[(MemberId, i64)]) -> Result<(), SplitError> {
    validate(values, |value| value > 0, SplitError::NonPositiveValue)
}

/// Checks computed shares: at least one, each member once, none negative.
/// Zero is allowed because splitting a small amount among many people can
/// leave someone with nothing (0.02 € among three gives 0.01, 0.01, 0.00).
pub(crate) fn validate_shares(values: &[(MemberId, i64)]) -> Result<(), SplitError> {
    validate(values, |value| value >= 0, SplitError::NegativeShare)
}

fn validate(
    values: &[(MemberId, i64)],
    valid: impl Fn(i64) -> bool,
    invalid: impl Fn(MemberId) -> SplitError,
) -> Result<(), SplitError> {
    if values.is_empty() {
        return Err(SplitError::NoParticipants);
    }
    let mut seen = BTreeSet::new();
    for &(member, value) in values {
        if !seen.insert(member) {
            return Err(SplitError::DuplicateMember(member));
        }
        if !valid(value) {
            return Err(invalid(member));
        }
    }
    Ok(())
}

/// Splits a non-negative `total` proportionally to non-negative `weights`.
/// If all weights are zero, everyone gets zero; callers only do that with a
/// total of zero.
///
/// Every member first gets the floor of their exact share. The few minor
/// units left over (fewer than members with a fractional part, so never to
/// a zero weight) go one each to the largest remainders, ties to the lower
/// member ID. `i128` keeps `total * weight` from overflowing.
pub(crate) fn largest_remainder(total: i64, weights: &[(MemberId, i64)]) -> Vec<i64> {
    let total = i128::from(total);
    let weight_sum: i128 = weights.iter().map(|&(_, weight)| i128::from(weight)).sum();
    if weight_sum == 0 {
        debug_assert_eq!(total, 0, "a positive total needs a positive weight");
        return vec![0; weights.len()];
    }

    let mut amounts = Vec::with_capacity(weights.len());
    let mut remainders = Vec::with_capacity(weights.len());
    for (index, &(member, weight)) in weights.iter().enumerate() {
        let exact = total * i128::from(weight);
        amounts.push(exact / weight_sum);
        remainders.push((Reverse(exact % weight_sum), member, index));
    }

    let leftover = total - amounts.iter().sum::<i128>();
    let leftover = usize::try_from(leftover).expect("leftover is below the participant count");
    remainders.sort_unstable();
    for &(_, _, index) in remainders.iter().take(leftover) {
        amounts[index] += 1;
    }

    amounts
        .into_iter()
        .map(|amount| i64::try_from(amount).expect("a share never exceeds the total"))
        .collect()
}

#[cfg(test)]
mod tests;
