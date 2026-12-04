//! Query parameters that narrow lists and sums of entries, shared by
//! statistics (ADR 0006) and the list of entries (ADR 0006).

use chrono::NaiveDate;
use domain::{CategoryFilter, CategoryId, Period};
use uuid::Uuid;

use crate::problem_details::Problem;
use crate::routes::expense::date;

/// The days from `from` to `to`, both included; either may be open.
///
/// # Errors
///
/// 422 `invalid_date` or `invalid_period`.
pub(crate) fn period(from: Option<NaiveDate>, to: Option<NaiveDate>) -> Result<Period, Problem> {
    let from = from.map(date).transpose()?;
    let to = to.map(date).transpose()?;
    Period::new(from, to).map_err(|_| Problem::invalid("invalid_period", "`to` is before `from`."))
}

/// A category's ID, or `none` for entries without one.
///
/// # Errors
///
/// 422 `invalid_category`.
pub(crate) fn category_filter(category: Option<&str>) -> Result<CategoryFilter, Problem> {
    Ok(match category {
        None => CategoryFilter::All,
        Some("none") => CategoryFilter::Uncategorized,
        Some(id) => Uuid::parse_str(id)
            .map(|id| CategoryFilter::Only(CategoryId::from_uuid(id)))
            .map_err(|_| {
                Problem::invalid(
                    "invalid_category",
                    "`category` is a category's ID or `none`.",
                )
            })?,
    })
}
