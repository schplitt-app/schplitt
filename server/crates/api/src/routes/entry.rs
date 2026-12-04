//! `/api/v1/groups/{groupId}/entries`: a group's expenses and payments in
//! one list, filtered and page by page (ADR 0006).

use application::ports::EntryPage;
use axum::Json;
use axum::extract::State;
use chrono::NaiveDate;
use domain::{Entry, EntryFilter, GroupId, MemberId, SearchText};
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams, QueryParams};
use crate::filter_query::{category_filter, period};
use crate::page::{self, PageQuery};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::expense::ExpenseResponse;
use crate::routes::group::problem;
use crate::routes::payment::PaymentResponse;
use crate::state::AppState;

#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
#[serde(deny_unknown_fields)]
pub struct EntryQuery {
    /// Entries per page, 1 to 200; 50 by default.
    #[param(minimum = 1, maximum = 200)]
    pub limit: Option<usize>,
    /// `nextCursor` of the previous page, asked for with the same filters.
    pub cursor: Option<String>,
    /// Text an expense's title or note, or a payment's note, contains,
    /// ignoring case; up to 100 characters.
    #[param(example = "dinner")]
    pub q: Option<String>,
    /// Only expenses of this category, or with `none` only those without
    /// one; either leaves payments out.
    #[param(example = "none")]
    pub category: Option<String>,
    /// Only expenses this member paid or shares in, and payments they
    /// sent or received.
    pub member: Option<Uuid>,
    /// The first day to show; open if left out.
    pub from: Option<NaiveDate>,
    /// The last day to show; open if left out.
    pub to: Option<NaiveDate>,
}

/// An expense or a payment, told apart by `type`.
#[derive(Debug, Serialize, ToSchema)]
#[serde(tag = "type", rename_all = "lowercase")]
pub enum EntryResponse {
    Expense(ExpenseResponse),
    Payment(PaymentResponse),
}

/// A page of a group's expenses and payments.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct EntryPageResponse {
    /// Newest first: by date, then by ID.
    pub entries: Vec<EntryResponse>,
    /// Pass it as `cursor` with the same filters to get the next page;
    /// `null` on the last one.
    pub next_cursor: Option<String>,
}

/// The group's expenses and payments together, newest first, page by page.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/entries",
    tag = "entries",
    operation_id = "listEntries",
    params(("groupId" = Uuid, Path, description = "The group's ID"), EntryQuery),
    responses(
        (status = OK, description = "A page of the expenses and payments that match", body = EntryPageResponse),
        (status = BAD_REQUEST, description = "A parameter is malformed", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_limit`, `invalid_cursor`, `invalid_search` (longer than 100 characters), `invalid_date`, `invalid_period` (`to` before `from`) or `invalid_category`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_entries(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    QueryParams(query): QueryParams<EntryQuery>,
) -> Result<Json<EntryPageResponse>, Problem> {
    let (size, after) = PageQuery {
        limit: query.limit,
        cursor: query.cursor.clone(),
    }
    .parse()?;
    let filter = query.filter()?;
    let page = state
        .entries
        .execute(user.id, GroupId::from_uuid(group_id), &filter, after, size)
        .await
        .map_err(problem)?;
    Ok(Json(page.into()))
}

impl EntryQuery {
    fn filter(&self) -> Result<EntryFilter, Problem> {
        let text = self
            .q
            .as_deref()
            .map(SearchText::parse)
            .transpose()
            .map_err(|_| Problem::invalid("invalid_search", "`q` has at most 100 characters."))?
            .flatten();
        Ok(EntryFilter {
            period: period(self.from, self.to)?,
            category: category_filter(self.category.as_deref())?,
            member: self.member.map(MemberId::from_uuid),
            text,
        })
    }
}

impl From<Entry> for EntryResponse {
    fn from(entry: Entry) -> Self {
        match entry {
            Entry::Expense(expense) => Self::Expense(expense.into()),
            Entry::Payment(payment) => Self::Payment(payment.into()),
        }
    }
}

impl From<EntryPage> for EntryPageResponse {
    fn from(page: EntryPage) -> Self {
        Self {
            entries: page.items.into_iter().map(Into::into).collect(),
            next_cursor: page.next.as_ref().map(page::format),
        }
    }
}
