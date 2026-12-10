//! `/api/v1/groups/{groupId}/expenses`: who paid how much for what, and
//! how it is split (ADR 0005).

use std::collections::HashMap;

use application::ports::ExpensePage;
use axum::Json;
use axum::extract::State;
use axum::http::{StatusCode, header};
use axum::response::IntoResponse;
use chrono::{Datelike, NaiveDate};
use domain::{
    CategoryId, Expense, ExpenseDetails, ExpenseId, ExpenseTitle, GroupId, MemberId, Money, Note,
    Payers, RateSnapshot, RateSource, Split, parse_rate,
};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams, QueryParams};
use crate::page::{self, PageQuery};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::{
    VersionQuery, currency, invalid_exchange_rate, invalid_payers, invalid_split, problem,
};
use crate::state::AppState;

/// How an expense is split among its participants.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, ToSchema)]
#[serde(rename_all = "lowercase")]
pub enum SplitMethod {
    /// Everyone pays the same; shares carry no `value`.
    Equal,
    /// In proportion to whole-number weights in `value`, such as 2 for a
    /// couple and 1 for a single person.
    Shares,
    /// Percentages in basis points in `value` (33.33 % = 3333), adding
    /// up to 10000.
    Percent,
    /// Fixed amounts in minor units of the expense's currency in
    /// `value`, adding up to the amount.
    Exact,
}

/// Where the exchange rate came from.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
#[serde(rename_all = "lowercase")]
pub enum ExchangeRateSource {
    /// The European Central Bank's reference rate of the day.
    Ecb,
    /// Entered by a member.
    Manual,
}

impl From<RateSource> for ExchangeRateSource {
    fn from(source: RateSource) -> Self {
        match source {
            RateSource::Ecb => Self::Ecb,
            RateSource::Manual => Self::Manual,
        }
    }
}

/// A member who paid for an expense.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct PayerRequest {
    pub member_id: Uuid,
    /// What the member paid, in minor units of the expense's currency.
    #[schema(example = 4250)]
    pub amount: i64,
}

/// A participant of an expense.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct ShareRequest {
    pub member_id: Uuid,
    /// Required unless the split is `equal`, where it must be left out;
    /// see `SplitMethod`.
    #[serde(default)]
    pub value: Option<i64>,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreateExpenseRequest {
    /// 1 to 200 characters.
    #[schema(example = "Dinner")]
    pub title: String,
    /// A built-in category or one of the group's own.
    #[serde(default)]
    pub category_id: Option<Uuid>,
    /// The day the money was spent.
    pub spent_on: NaiveDate,
    /// What was paid, in minor units of `currency`: 1 to 10^12.
    #[schema(example = 4250)]
    pub amount: i64,
    /// ISO 4217 code.
    #[schema(example = "EUR")]
    pub currency: String,
    /// Only if `currency` is not the group's base currency: how many units
    /// of the base currency one unit of `currency` is worth, as a decimal
    /// string with at most 10 decimal places. Left out, the expense gets
    /// the ECB reference rate of `spentOn` (see `getExchangeRate`); if the
    /// server has none, `exchange_rate_required`.
    #[serde(default)]
    #[schema(example = "0.9234")]
    pub exchange_rate: Option<String>,
    /// Everyone who paid, each once with a positive amount; the amounts
    /// add up to `amount`. One payer pays it all.
    pub payers: Vec<PayerRequest>,
    pub split_method: SplitMethod,
    /// Everyone who shares the expense, each once.
    pub shares: Vec<ShareRequest>,
    /// Up to 2000 characters; may span lines.
    #[serde(default)]
    pub note: Option<String>,
}

/// The whole expense; fields left out are cleared or default as when
/// creating one.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateExpenseRequest {
    /// The version the change is based on.
    pub version: i64,
    pub title: String,
    #[serde(default)]
    pub category_id: Option<Uuid>,
    pub spent_on: NaiveDate,
    pub amount: i64,
    pub currency: String,
    #[serde(default)]
    pub exchange_rate: Option<String>,
    pub payers: Vec<PayerRequest>,
    pub split_method: SplitMethod,
    pub shares: Vec<ShareRequest>,
    #[serde(default)]
    pub note: Option<String>,
}

/// What a member paid for an expense.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PayerResponse {
    pub member_id: Uuid,
    /// In minor units of the expense's currency.
    pub amount: i64,
    /// In minor units of the group's base currency.
    pub base_amount: i64,
}

/// A participant's share of an expense.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ShareResponse {
    pub member_id: Uuid,
    /// What was entered for the member; `null` for an equal split.
    pub value: Option<i64>,
    /// The member's share in minor units of the expense's currency.
    pub amount: i64,
    /// The member's share in minor units of the group's base currency.
    pub base_amount: i64,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ExpenseResponse {
    pub id: Uuid,
    pub title: String,
    pub category_id: Option<Uuid>,
    pub spent_on: NaiveDate,
    /// In minor units of `currency`.
    pub amount: i64,
    #[schema(example = "EUR")]
    pub currency: String,
    /// Set for expenses in a foreign currency: how many units of the
    /// base currency one unit of `currency` was worth.
    #[schema(example = "0.9234")]
    pub exchange_rate: Option<String>,
    pub rate_source: Option<ExchangeRateSource>,
    /// The amount in minor units of the group's base currency, converted
    /// once when the expense was saved.
    pub base_amount: i64,
    /// Ordered by member ID; they add up to `amount` and `baseAmount`.
    pub payers: Vec<PayerResponse>,
    pub split_method: SplitMethod,
    /// Ordered by member ID; they add up to `amount` and `baseAmount`.
    pub shares: Vec<ShareResponse>,
    pub note: Option<String>,
    /// The member who recorded it, also after they left; `null` once
    /// their account is deleted.
    pub created_by: Option<Uuid>,
    /// Send it back when changing or deleting the expense.
    pub version: i64,
    /// How many receipts it has (`…/expenses/{expenseId}/receipts`). A
    /// sync pull sends it as it was when the expense last changed: adding
    /// a receipt does not change the expense, so clients that sync count
    /// the receipts they hold instead. Servers before 0.1.0-rc.10 leave
    /// it out; read it as 0 then.
    #[schema(example = 1)]
    pub receipt_count: Option<usize>,
}

/// A page of a group's expenses.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ExpensePageResponse {
    /// Newest first: by `spentOn`, then by ID.
    pub expenses: Vec<ExpenseResponse>,
    /// Pass it as `cursor` to get the next page; `null` on the last one.
    pub next_cursor: Option<String>,
}

/// The group's expenses, newest first, page by page.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/expenses",
    tag = "expenses",
    operation_id = "listExpenses",
    params(("groupId" = Uuid, Path, description = "The group's ID"), PageQuery),
    responses(
        (status = OK, description = "A page of expenses", body = ExpensePageResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_limit` or `invalid_cursor`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_expenses(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    QueryParams(query): QueryParams<PageQuery>,
) -> Result<Json<ExpensePageResponse>, Problem> {
    let (size, after) = query.parse()?;
    let page = state
        .expenses
        .list
        .execute(user.id, GroupId::from_uuid(group_id), after, size)
        .await
        .map_err(problem)?;
    Ok(Json(page.into()))
}

/// Records an expense; every member may, also for expenses others paid.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/expenses",
    tag = "expenses",
    operation_id = "createExpense",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = CreateExpenseRequest,
    responses(
        (status = CREATED, description = "The new expense", body = ExpenseResponse,
            headers(("Location" = String, description = "The expense's URL"))),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`base_currency_changed`: the group's base currency changed in the meantime", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_title`, `invalid_date`, `invalid_amount`, `unknown_currency`, `exchange_rate_required`, `exchange_rate_not_allowed`, `invalid_exchange_rate`, `invalid_payers`, `invalid_split`, `unknown_member`, `unknown_category` or `invalid_note`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn create_expense(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<CreateExpenseRequest>,
) -> Result<impl IntoResponse, Problem> {
    let details = ExpenseFields::from(request).details()?;
    let expense = state
        .expenses
        .add
        .execute(user.id, GroupId::from_uuid(group_id), None, &details)
        .await
        .map_err(problem)?;
    let location = format!("/api/v1/groups/{group_id}/expenses/{}", expense.id);
    Ok((
        StatusCode::CREATED,
        [(header::LOCATION, location)],
        Json(ExpenseResponse::from(expense)),
    ))
}

/// One expense of the group.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/expenses/{expenseId}",
    tag = "expenses",
    operation_id = "getExpense",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
    ),
    responses(
        (status = OK, description = "The expense", body = ExpenseResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or expense, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_expense(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id)): PathParams<(Uuid, Uuid)>,
) -> Result<Json<ExpenseResponse>, Problem> {
    let expense = state
        .expenses
        .get
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
        )
        .await
        .map_err(problem)?;
    Ok(Json(expense.into()))
}

/// Replaces an expense as a whole.
#[utoipa::path(
    put,
    path = "/groups/{groupId}/expenses/{expenseId}",
    tag = "expenses",
    operation_id = "updateExpense",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
    ),
    request_body = UpdateExpenseRequest,
    responses(
        (status = OK, description = "The changed expense", body = ExpenseResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the expenses they recorded or paid", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or expense, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the expense; `base_currency_changed`", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "As for creating an expense", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_expense(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id)): PathParams<(Uuid, Uuid)>,
    JsonBody(request): JsonBody<UpdateExpenseRequest>,
) -> Result<Json<ExpenseResponse>, Problem> {
    let version = request.version;
    let details = ExpenseFields::from(request).details()?;
    let expense = state
        .expenses
        .update
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
            version,
            &details,
        )
        .await
        .map_err(problem)?;
    Ok(Json(expense.into()))
}

/// Deletes an expense.
#[utoipa::path(
    delete,
    path = "/groups/{groupId}/expenses/{expenseId}",
    tag = "expenses",
    operation_id = "deleteExpense",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
        VersionQuery,
    ),
    responses(
        (status = NO_CONTENT, description = "The expense is deleted"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members delete only the expenses they recorded or paid", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or expense, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the expense", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_expense(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id)): PathParams<(Uuid, Uuid)>,
    QueryParams(query): QueryParams<VersionQuery>,
) -> Result<StatusCode, Problem> {
    state
        .expenses
        .delete
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
            query.version,
        )
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// The fields that creating and replacing an expense share.
pub(crate) struct ExpenseFields {
    title: String,
    category_id: Option<Uuid>,
    spent_on: NaiveDate,
    amount: i64,
    currency: String,
    exchange_rate: Option<String>,
    payers: Vec<PayerRequest>,
    split_method: SplitMethod,
    shares: Vec<ShareRequest>,
    note: Option<String>,
}

impl From<CreateExpenseRequest> for ExpenseFields {
    fn from(request: CreateExpenseRequest) -> Self {
        Self {
            title: request.title,
            category_id: request.category_id,
            spent_on: request.spent_on,
            amount: request.amount,
            currency: request.currency,
            exchange_rate: request.exchange_rate,
            payers: request.payers,
            split_method: request.split_method,
            shares: request.shares,
            note: request.note,
        }
    }
}

impl From<UpdateExpenseRequest> for ExpenseFields {
    fn from(request: UpdateExpenseRequest) -> Self {
        Self {
            title: request.title,
            category_id: request.category_id,
            spent_on: request.spent_on,
            amount: request.amount,
            currency: request.currency,
            exchange_rate: request.exchange_rate,
            payers: request.payers,
            split_method: request.split_method,
            shares: request.shares,
            note: request.note,
        }
    }
}

impl ExpenseFields {
    /// Parses the fields into domain values. The use case checks the
    /// rest: amounts, sums and members.
    pub(crate) fn details(self) -> Result<ExpenseDetails, Problem> {
        let title = ExpenseTitle::parse(&self.title).map_err(|_| {
            Problem::invalid(
                "invalid_title",
                "Titles have 1 to 200 characters, without characters that are not shown.",
            )
        })?;
        Ok(ExpenseDetails {
            title,
            category: self.category_id.map(CategoryId::from_uuid),
            spent_on: date(self.spent_on)?,
            amount: Money::new(self.amount, currency(&self.currency)?),
            rate: exchange_rate(self.exchange_rate.as_deref())?,
            payers: payers(&self.payers)?,
            split: split(self.split_method, &self.shares)?,
            note: note(self.note.as_deref())?,
        })
    }
}

/// Four-digit years keep dates in the same ISO 8601 form everywhere.
pub(crate) fn date(date: NaiveDate) -> Result<NaiveDate, Problem> {
    if (1..=9999).contains(&date.year()) {
        Ok(date)
    } else {
        Err(Problem::invalid(
            "invalid_date",
            "Dates have years from 0001 to 9999.",
        ))
    }
}

/// A rate a member entered.
pub(crate) fn exchange_rate(input: Option<&str>) -> Result<Option<RateSnapshot>, Problem> {
    input
        .map(|rate| {
            parse_rate(rate).map(|value| RateSnapshot {
                value,
                source: RateSource::Manual,
            })
        })
        .transpose()
        .map_err(|_| invalid_exchange_rate())
}

pub(crate) fn note(input: Option<&str>) -> Result<Option<Note>, Problem> {
    Ok(input
        .map(Note::parse)
        .transpose()
        .map_err(|_| {
            Problem::invalid(
                "invalid_note",
                "Notes have up to 2000 characters, without characters that are not \
                 shown other than line breaks and tabs.",
            )
        })?
        .flatten())
}

/// The payers as entered; whether they add up to the amount is the
/// domain's call.
fn payers(payers: &[PayerRequest]) -> Result<Payers, Problem> {
    Payers::new(
        payers
            .iter()
            .map(|payer| (MemberId::from_uuid(payer.member_id), payer.amount)),
    )
    .map_err(|_| invalid_payers())
}

/// The split as entered; whether the values fit the method is the
/// domain's call.
fn split(method: SplitMethod, shares: &[ShareRequest]) -> Result<Split, Problem> {
    let values = shares
        .iter()
        .map(|share| (MemberId::from_uuid(share.member_id), share.value));
    Split::from_values(method.into(), values).map_err(|_| invalid_split())
}

impl From<SplitMethod> for domain::SplitMethod {
    fn from(method: SplitMethod) -> Self {
        match method {
            SplitMethod::Equal => Self::Equal,
            SplitMethod::Shares => Self::Shares,
            SplitMethod::Percent => Self::Percent,
            SplitMethod::Exact => Self::Exact,
        }
    }
}

impl From<domain::SplitMethod> for SplitMethod {
    fn from(method: domain::SplitMethod) -> Self {
        match method {
            domain::SplitMethod::Equal => Self::Equal,
            domain::SplitMethod::Shares => Self::Shares,
            domain::SplitMethod::Percent => Self::Percent,
            domain::SplitMethod::Exact => Self::Exact,
        }
    }
}

impl From<ExpensePage> for ExpensePageResponse {
    fn from(page: ExpensePage) -> Self {
        Self {
            expenses: page.items.into_iter().map(Into::into).collect(),
            next_cursor: page.next.as_ref().map(page::format),
        }
    }
}

impl From<Expense> for ExpenseResponse {
    fn from(expense: Expense) -> Self {
        let details = expense.details;
        let values: HashMap<MemberId, Option<i64>> = details.split.values().into_iter().collect();
        Self {
            id: expense.id.as_uuid(),
            title: details.title.as_str().to_owned(),
            category_id: details.category.map(CategoryId::as_uuid),
            spent_on: details.spent_on,
            amount: details.amount.minor(),
            currency: details.amount.currency().code().to_owned(),
            exchange_rate: details.rate.map(|rate| rate.value.to_string()),
            rate_source: details.rate.map(|rate| rate.source.into()),
            base_amount: expense.amounts.base_amount.minor(),
            payers: expense
                .amounts
                .payers
                .iter()
                .map(|payer| PayerResponse {
                    member_id: payer.member.as_uuid(),
                    amount: payer.amount.minor(),
                    base_amount: payer.base_amount.minor(),
                })
                .collect(),
            split_method: details.split.method().into(),
            shares: expense
                .amounts
                .shares
                .iter()
                .map(|share| ShareResponse {
                    member_id: share.member.as_uuid(),
                    value: values.get(&share.member).copied().flatten(),
                    amount: share.amount.minor(),
                    base_amount: share.base_amount.minor(),
                })
                .collect(),
            note: details.note.map(|note| note.as_str().to_owned()),
            created_by: expense.created_by.map(MemberId::as_uuid),
            version: expense.version,
            receipt_count: Some(expense.receipts),
        }
    }
}
