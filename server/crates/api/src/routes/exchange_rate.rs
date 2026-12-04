//! `/api/v1/exchange-rates`: the ECB reference rate an expense or payment
//! gets when nobody enters a rate (ADR 0003), so clients can show it
//! before saving.

use axum::Json;
use axum::extract::State;
use chrono::NaiveDate;
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};

use crate::extractors::{CurrentUser, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::expense::date;
use crate::routes::group::currency;
use crate::state::AppState;

#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
#[serde(deny_unknown_fields)]
pub struct ExchangeRateQuery {
    /// The entry's currency, an ISO 4217 code.
    #[param(example = "USD")]
    pub from: String,
    /// The group's base currency, an ISO 4217 code.
    #[param(example = "EUR")]
    pub to: String,
    /// The day the money was spent or paid.
    pub date: NaiveDate,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ExchangeRateResponse {
    #[schema(example = "USD")]
    pub from: String,
    #[schema(example = "EUR")]
    pub to: String,
    /// How many units of `to` one unit of `from` is worth, as a decimal
    /// string with at most 10 decimal places; crossed through the euro.
    #[schema(example = "0.8950948801")]
    pub rate: String,
    /// The day the ECB published the rate for: `date` or up to six days
    /// before, as the ECB publishes none on weekends and holidays.
    pub published_on: NaiveDate,
}

/// The ECB reference rate an entry on a day would get.
#[utoipa::path(
    get,
    path = "/exchange-rates",
    tag = "exchange-rates",
    operation_id = "getExchangeRate",
    params(ExchangeRateQuery),
    responses(
        (status = OK, description = "The rate", body = ExchangeRateResponse),
        (status = BAD_REQUEST, description = "A parameter is missing or malformed", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "`exchange_rate_unavailable`: the server has no ECB rate for these currencies near this day; enter one by hand", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`unknown_currency`, `same_currency` or `invalid_date`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_exchange_rate(
    State(state): State<AppState>,
    CurrentUser(_): CurrentUser,
    QueryParams(query): QueryParams<ExchangeRateQuery>,
) -> Result<Json<ExchangeRateResponse>, Problem> {
    let (from, to) = (currency(&query.from)?, currency(&query.to)?);
    if from == to {
        return Err(Problem::invalid(
            "same_currency",
            "An exchange rate needs two different currencies.",
        ));
    }
    let found = state
        .exchange_rate
        .execute(from, to, date(query.date)?)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot read the reference rates");
            Problem::internal()
        })?
        .ok_or_else(|| {
            Problem::not_found_because(
                "exchange_rate_unavailable",
                "The server has no ECB reference rate for these currencies near this day.",
            )
        })?;
    Ok(Json(ExchangeRateResponse {
        from: from.code().to_owned(),
        to: to.code().to_owned(),
        rate: found.rate.to_string(),
        published_on: found.published_on,
    }))
}
