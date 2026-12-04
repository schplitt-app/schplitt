//! `GET /api/v1/currencies`: the currencies the server accepts and how many
//! decimals each one has (ADR 0003), so clients turn amounts into minor
//! units the way the server does. Browsers' own data (CLDR) differs from
//! ISO 4217 for some currencies.

use axum::Json;
use axum::http::{HeaderValue, header};
use axum::response::IntoResponse;
use domain::Currency;
use serde::Serialize;
use utoipa::ToSchema;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct CurrencyResponse {
    /// ISO 4217 code.
    #[schema(example = "EUR")]
    pub code: &'static str,
    /// Decimals of the minor unit: amounts are sent in units of
    /// 10^-minorUnits (EUR 2, JPY 0, KWD 3).
    #[schema(example = 2)]
    pub minor_units: u8,
}

/// The currencies groups, expenses and payments may use.
#[utoipa::path(
    get,
    path = "/currencies",
    tag = "currencies",
    operation_id = "listCurrencies",
    security(()),
    responses(
        (status = OK, description = "All currencies, ordered by code", body = [CurrencyResponse]),
    ),
)]
pub(crate) async fn list_currencies() -> impl IntoResponse {
    let currencies: Vec<CurrencyResponse> = Currency::all()
        .map(|currency| CurrencyResponse {
            code: currency.code(),
            minor_units: currency.minor_units(),
        })
        .collect();
    (
        // Changes only with a new server version.
        [(
            header::CACHE_CONTROL,
            HeaderValue::from_static("public, max-age=86400"),
        )],
        Json(currencies),
    )
}
