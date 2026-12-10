//! `GET /api/v1/receipt-limits`: what receipts this server takes, so
//! clients refuse a file before sending it, not after (ADR 0006).

use axum::Json;
use axum::extract::State;
use domain::Receipt;
use serde::Serialize;
use utoipa::ToSchema;

use crate::extractors::CurrentUser;
use crate::problem_details::ProblemBody;
use crate::state::AppState;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ReceiptLimitsResponse {
    /// The largest file the server takes, in bytes (`RECEIPT_MAX_BYTES`);
    /// larger ones get 413 `receipt_too_large`.
    #[schema(example = 10_485_760)]
    pub max_bytes: u64,
    /// Most receipts of one expense; more get 409 `too_many_receipts`.
    #[schema(example = 10)]
    pub max_per_expense: usize,
    /// Most receipts a user may add within an hour, deleted ones included
    /// (`RECEIPT_UPLOADS_PER_HOUR`); more get 429 `too_many_uploads`.
    /// Absent if there is no such limit.
    #[schema(example = 50)]
    #[serde(skip_serializing_if = "Option::is_none")]
    pub uploads_per_hour: Option<usize>,
}

/// What receipts this server takes.
#[utoipa::path(
    get,
    path = "/receipt-limits",
    tag = "receipts",
    operation_id = "getReceiptLimits",
    responses(
        (status = OK, description = "The limits for receipts", body = ReceiptLimitsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_receipt_limits(
    State(state): State<AppState>,
    CurrentUser(_): CurrentUser,
) -> Json<ReceiptLimitsResponse> {
    Json(ReceiptLimitsResponse {
        max_bytes: state.receipts.add.max_bytes(),
        max_per_expense: Receipt::MAX_PER_EXPENSE,
        uploads_per_hour: state.receipts.add.uploads_per_hour(),
    })
}
