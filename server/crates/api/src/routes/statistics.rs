//! `/api/v1/groups/{groupId}/statistics`: where a group's money went
//! (ADR 0006).

use axum::Json;
use axum::extract::State;
use chrono::{Datelike, NaiveDate};
use domain::{CategoryId, CategorySum, GroupId, MemberId, Statistics, StatisticsFilter};
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams, QueryParams};
use crate::filter_query::{category_filter, period};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::problem;
use crate::state::AppState;

#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
#[serde(deny_unknown_fields)]
pub struct StatisticsQuery {
    /// The first day that counts; open if left out.
    pub from: Option<NaiveDate>,
    /// The last day that counts; open if left out.
    pub to: Option<NaiveDate>,
    /// Count only this member's shares, and only what they paid.
    pub member: Option<Uuid>,
    /// Count only this category's expenses, or with `none` only those
    /// without a category.
    #[param(example = "none")]
    pub category: Option<String>,
}

/// What counted in one category.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct CategorySumResponse {
    /// `null` for expenses without a category.
    #[schema(required)]
    pub category_id: Option<Uuid>,
    /// In minor units of the base currency.
    pub amount: i64,
}

/// What counted in one calendar month.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct MonthSumResponse {
    #[schema(example = "2026-11")]
    pub month: String,
    /// In minor units of the base currency.
    pub amount: i64,
    /// Ordered like the categories of the whole response.
    pub categories: Vec<CategorySumResponse>,
}

/// What one member paid for the expenses that counted, and their share.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct MemberSumResponse {
    /// May be a removed member.
    pub member_id: Uuid,
    /// The expenses this member paid, in minor units of the base currency.
    pub paid: i64,
    /// This member's shares, in minor units of the base currency.
    pub share: i64,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct StatisticsResponse {
    /// The group's base currency; all amounts are in it.
    #[schema(example = "EUR")]
    pub currency: String,
    /// The sum of the expenses that counted, or of the member's shares of
    /// them.
    pub total: i64,
    /// Largest first; equal sums by category ID, expenses without a
    /// category last. Categories with nothing are left out.
    pub categories: Vec<CategorySumResponse>,
    /// Oldest first; months with nothing are left out.
    pub months: Vec<MonthSumResponse>,
    /// Ordered by member ID; members with nothing are left out. Without
    /// `member`, both what they paid and their shares add up to `total`.
    pub members: Vec<MemberSumResponse>,
}

/// Where the group's money went, by category, month and member.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/statistics",
    tag = "statistics",
    operation_id = "getStatistics",
    params(("groupId" = Uuid, Path, description = "The group's ID"), StatisticsQuery),
    responses(
        (status = OK, description = "Sums of the expenses that are not deleted; payments do not count", body = StatisticsResponse),
        (status = BAD_REQUEST, description = "A parameter is malformed", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_date`, `invalid_period` (`to` before `from`) or `invalid_category`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_statistics(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    QueryParams(query): QueryParams<StatisticsQuery>,
) -> Result<Json<StatisticsResponse>, Problem> {
    let filter = query.filter()?;
    let statistics = state
        .statistics
        .execute(user.id, GroupId::from_uuid(group_id), &filter)
        .await
        .map_err(problem)?;
    Ok(Json(statistics.into()))
}

impl StatisticsQuery {
    fn filter(&self) -> Result<StatisticsFilter, Problem> {
        Ok(StatisticsFilter {
            period: period(self.from, self.to)?,
            category: category_filter(self.category.as_deref())?,
            member: self.member.map(MemberId::from_uuid),
        })
    }
}

impl From<&CategorySum> for CategorySumResponse {
    fn from(sum: &CategorySum) -> Self {
        Self {
            category_id: sum.category.map(CategoryId::as_uuid),
            amount: sum.amount.minor(),
        }
    }
}

impl From<Statistics> for StatisticsResponse {
    fn from(statistics: Statistics) -> Self {
        Self {
            currency: statistics.currency().code().to_owned(),
            total: statistics.total().minor(),
            categories: statistics.categories().iter().map(Into::into).collect(),
            months: statistics
                .months()
                .iter()
                .map(|month| MonthSumResponse {
                    month: month_of(month.month),
                    amount: month.amount.minor(),
                    categories: month.categories.iter().map(Into::into).collect(),
                })
                .collect(),
            members: statistics
                .members()
                .iter()
                .map(|sum| MemberSumResponse {
                    member_id: sum.member.as_uuid(),
                    paid: sum.paid.minor(),
                    share: sum.share.minor(),
                })
                .collect(),
        }
    }
}

/// `2026-11` for any day in November 2026.
fn month_of(day: NaiveDate) -> String {
    format!("{:04}-{:02}", day.year(), day.month())
}
