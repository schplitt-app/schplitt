//! Where a group's money went: sums of its expenses by category, month and
//! member in the base currency (ADR 0006).

use std::cmp::Reverse;
use std::collections::BTreeMap;

use chrono::{Datelike, NaiveDate};

use crate::category::CategoryId;
use crate::currency::Currency;
use crate::member::MemberId;
use crate::money::{Money, MoneyError};

/// The days whose expenses count. Both ends are included, and either may
/// be open.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Period {
    start: Option<NaiveDate>,
    end: Option<NaiveDate>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
#[error("the period ends before it starts")]
pub struct InvertedPeriod;

impl Period {
    /// # Errors
    ///
    /// [`InvertedPeriod`] if `end` is before `start`.
    pub fn new(start: Option<NaiveDate>, end: Option<NaiveDate>) -> Result<Self, InvertedPeriod> {
        match (start, end) {
            (Some(start), Some(end)) if end < start => Err(InvertedPeriod),
            _ => Ok(Self { start, end }),
        }
    }

    #[must_use]
    pub const fn start(self) -> Option<NaiveDate> {
        self.start
    }

    #[must_use]
    pub const fn end(self) -> Option<NaiveDate> {
        self.end
    }

    #[must_use]
    pub fn contains(self, date: NaiveDate) -> bool {
        self.start.is_none_or(|start| start <= date) && self.end.is_none_or(|end| date <= end)
    }
}

/// Which categories count.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum CategoryFilter {
    #[default]
    All,
    /// Only expenses without a category.
    Uncategorized,
    Only(CategoryId),
}

impl CategoryFilter {
    #[must_use]
    pub fn matches(self, category: Option<CategoryId>) -> bool {
        match self {
            Self::All => true,
            Self::Uncategorized => category.is_none(),
            Self::Only(only) => category == Some(only),
        }
    }
}

/// Which expenses count, and whose shares of them.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct StatisticsFilter {
    pub period: Period,
    pub category: CategoryFilter,
    /// Count only this member's shares instead of whole expenses, and
    /// only what this member paid.
    pub member: Option<MemberId>,
}

/// What counted in one category.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CategorySum {
    /// `None` for expenses without a category.
    pub category: Option<CategoryId>,
    pub amount: Money,
}

/// What counted in one calendar month.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MonthSum {
    /// The first day of the month.
    pub month: NaiveDate,
    pub amount: Money,
    /// Ordered like [`Statistics::categories`].
    pub categories: Vec<CategorySum>,
}

/// What one member paid for the expenses that counted, and their share
/// of them.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct MemberSum {
    pub member: MemberId,
    pub paid: Money,
    pub share: Money,
}

/// Sums of a group's expenses in its base currency. Without a member in
/// the filter, the total is the sum of the expenses, and both what the
/// members paid and their shares add up to it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Statistics {
    currency: Currency,
    total: Money,
    categories: Vec<CategorySum>,
    months: Vec<MonthSum>,
    members: Vec<MemberSum>,
}

impl Statistics {
    /// Statistics from sums added up elsewhere, e.g. by the database:
    /// `spending` per day of a month (any day stands for its month) and
    /// category, `members` as what each paid and their share. Rows for
    /// the same month and category, or the same member, are added up;
    /// sums of zero are left out.
    ///
    /// # Errors
    ///
    /// [`MoneyError::Overflow`] if a sum does not fit into `i64`.
    pub fn from_sums(
        currency: Currency,
        spending: impl IntoIterator<Item = (NaiveDate, Option<CategoryId>, i64)>,
        members: impl IntoIterator<Item = (MemberId, i64, i64)>,
    ) -> Result<Self, MoneyError> {
        let mut by_month: BTreeMap<NaiveDate, BTreeMap<Option<CategoryId>, i128>> = BTreeMap::new();
        for (day, category, amount) in spending {
            let month = day.with_day(1).unwrap_or(day);
            *by_month
                .entry(month)
                .or_default()
                .entry(category)
                .or_default() += i128::from(amount);
        }
        let mut by_member: BTreeMap<MemberId, (i128, i128)> = BTreeMap::new();
        for (member, paid, share) in members {
            let sums = by_member.entry(member).or_default();
            sums.0 += i128::from(paid);
            sums.1 += i128::from(share);
        }

        let money = |minor: i128| {
            i64::try_from(minor)
                .map(|minor| Money::new(minor, currency))
                .map_err(|_| MoneyError::Overflow)
        };
        let mut by_category: BTreeMap<Option<CategoryId>, i128> = BTreeMap::new();
        for categories in by_month.values() {
            for (&category, &amount) in categories {
                *by_category.entry(category).or_default() += amount;
            }
        }
        let total = money(by_category.values().sum())?;
        let mut order: Vec<_> = by_category
            .into_iter()
            .filter(|(_, sum)| *sum != 0)
            .collect();
        order.sort_by_key(|&(category, sum)| (Reverse(sum), category.is_none(), category));
        let rank: BTreeMap<Option<CategoryId>, usize> = order
            .iter()
            .enumerate()
            .map(|(rank, &(category, _))| (category, rank))
            .collect();

        let mut months = Vec::with_capacity(by_month.len());
        for (month, categories) in by_month {
            let amount = categories.values().sum();
            if amount == 0 {
                continue;
            }
            let mut categories: Vec<_> = categories
                .into_iter()
                .filter(|(_, sum)| *sum != 0)
                .collect();
            categories
                .sort_by_key(|(category, _)| rank.get(category).copied().unwrap_or(usize::MAX));
            months.push(MonthSum {
                month,
                amount: money(amount)?,
                categories: category_sums(categories, money)?,
            });
        }
        let members = by_member
            .into_iter()
            .filter(|(_, sums)| *sums != (0, 0))
            .map(|(member, (paid, share))| {
                Ok(MemberSum {
                    member,
                    paid: money(paid)?,
                    share: money(share)?,
                })
            })
            .collect::<Result<_, MoneyError>>()?;
        Ok(Self {
            currency,
            total,
            categories: category_sums(order, money)?,
            months,
            members,
        })
    }

    #[must_use]
    pub const fn currency(&self) -> Currency {
        self.currency
    }

    #[must_use]
    pub const fn total(&self) -> Money {
        self.total
    }

    /// Largest first; equal sums by category ID, expenses without a
    /// category last.
    #[must_use]
    pub fn categories(&self) -> &[CategorySum] {
        &self.categories
    }

    /// Oldest first; months in which nothing counted are left out.
    #[must_use]
    pub fn months(&self) -> &[MonthSum] {
        &self.months
    }

    /// Ordered by member ID; may name removed members.
    #[must_use]
    pub fn members(&self) -> &[MemberSum] {
        &self.members
    }
}

fn category_sums(
    sums: Vec<(Option<CategoryId>, i128)>,
    money: impl Fn(i128) -> Result<Money, MoneyError>,
) -> Result<Vec<CategorySum>, MoneyError> {
    sums.into_iter()
        .map(|(category, amount)| {
            Ok(CategorySum {
                category,
                amount: money(amount)?,
            })
        })
        .collect()
}

#[cfg(test)]
mod tests;
