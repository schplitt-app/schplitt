//! `/api/v1/groups/{groupId}/expenses/{expenseId}/receipts`: photos and
//! PDFs of an expense's receipts (ADR 0006).

use application::use_cases::GroupError;
use axum::Json;
use axum::body::{Body, Bytes, to_bytes};
use axum::extract::State;
use axum::http::{HeaderMap, HeaderValue, StatusCode, header};
use axum::response::{IntoResponse, Response};
use domain::{ExpenseId, GroupId, Receipt, ReceiptId, ReceiptType};
use http_body_util::LengthLimitError;
use serde::Serialize;
use utoipa::openapi::RefOr;
use utoipa::openapi::schema::{KnownFormat, ObjectBuilder, Schema, SchemaFormat, Type};
use utoipa::{PartialSchema, ToSchema};
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::{VersionQuery, problem};
use crate::state::AppState;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ReceiptResponse {
    pub id: Uuid,
    pub expense_id: Uuid,
    /// What the file is, by its content: `image/jpeg`, `image/png`,
    /// `image/heic` or `application/pdf`.
    #[schema(example = "image/jpeg")]
    pub media_type: String,
    /// In bytes.
    pub size: u64,
    /// SHA-256 of the file, lowercase hex.
    pub sha256: String,
    /// The member who uploaded it, also after they left; `null` once their
    /// account is deleted.
    pub created_by: Option<Uuid>,
    /// Send it back when deleting the receipt.
    pub version: i64,
}

/// A receipt's file; only for the `OpenAPI` document.
pub struct ReceiptFile;

impl PartialSchema for ReceiptFile {
    fn schema() -> RefOr<Schema> {
        ObjectBuilder::new()
            .schema_type(Type::String)
            .format(Some(SchemaFormat::KnownFormat(KnownFormat::Binary)))
            .into()
    }
}

impl ToSchema for ReceiptFile {}

/// The receipts of an expense.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/expenses/{expenseId}/receipts",
    tag = "receipts",
    operation_id = "listReceipts",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
    ),
    responses(
        (status = OK, description = "The receipts, oldest first", body = [ReceiptResponse]),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or expense, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_receipts(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id)): PathParams<(Uuid, Uuid)>,
) -> Result<Json<Vec<ReceiptResponse>>, Problem> {
    let receipts = state
        .receipts
        .list
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
        )
        .await
        .map_err(problem)?;
    Ok(Json(receipts.into_iter().map(Into::into).collect()))
}

/// Uploads a receipt under the ID the client chose. The same upload sent
/// again answers 200 with the receipt stored before.
#[utoipa::path(
    put,
    path = "/groups/{groupId}/expenses/{expenseId}/receipts/{receiptId}",
    tag = "receipts",
    operation_id = "uploadReceipt",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
        ("receiptId" = Uuid, Path, description = "A UUIDv7 the client chose for the receipt"),
    ),
    request_body(
        content = ReceiptFile,
        content_type = "application/octet-stream",
        description = "The file: JPEG, PNG, HEIC or PDF, no larger than the server allows (`RECEIPT_MAX_BYTES`). The server goes by the content, not by `Content-Type`. Apps compress photos and remove their metadata first.",
    ),
    responses(
        (status = CREATED, description = "The receipt", body = ReceiptResponse),
        (status = OK, description = "The same upload came before", body = ReceiptResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the expenses they recorded or paid", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or expense, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`id_taken`: another file has this ID; `too_many_receipts`", body = ProblemBody, content_type = "application/problem+json"),
        (status = TOO_MANY_REQUESTS, description = "`too_many_uploads`: the user added as many receipts within the last hour as the server allows (`GET /receipt-limits`); `Retry-After` says when the next may come", body = ProblemBody, content_type = "application/problem+json"),
        (status = BAD_REQUEST, description = "`incomplete_body`: the upload broke off; send it again", body = ProblemBody, content_type = "application/problem+json"),
        (status = PAYLOAD_TOO_LARGE, description = "`receipt_too_large`: the file is larger than the server allows", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`not_a_receipt`, or `invalid_id` for a receipt ID that is no UUIDv7", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn upload_receipt(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id, receipt_id)): PathParams<(Uuid, Uuid, Uuid)>,
    headers: HeaderMap,
    body: Body,
) -> Result<Response, Problem> {
    if receipt_id.get_version_num() != 7 {
        return Err(Problem::invalid(
            "invalid_id",
            "New receipts need a UUIDv7 as their ID.",
        ));
    }
    let add = &state.receipts.add;
    let (group, expense) = (
        GroupId::from_uuid(group_id),
        ExpenseId::from_uuid(expense_id),
    );
    // Refuse before reading the body what would be refused after it.
    if declared_length(&headers).is_some_and(|length| length > add.max_bytes()) {
        return Err(problem(GroupError::ReceiptTooLarge));
    }
    add.authorize(user.id, group, expense)
        .await
        .map_err(problem)?;
    let content = read_limited(body, add.max_bytes()).await?;
    let added = add
        .execute(
            user.id,
            group,
            expense,
            ReceiptId::from_uuid(receipt_id),
            content,
        )
        .await
        .map_err(problem)?;
    let status = if added.created {
        StatusCode::CREATED
    } else {
        StatusCode::OK
    };
    Ok((status, Json(ReceiptResponse::from(added.receipt))).into_response())
}

/// One receipt's file, as it was uploaded.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/expenses/{expenseId}/receipts/{receiptId}",
    tag = "receipts",
    operation_id = "getReceipt",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
        ("receiptId" = Uuid, Path, description = "The receipt's ID"),
    ),
    responses(
        (status = OK, description = "The file, with the receipt's `mediaType` as `Content-Type`; it never changes. Images come inline, PDFs as a download", body = ReceiptFile, content_type = "application/octet-stream"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, expense or receipt, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_receipt(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id, receipt_id)): PathParams<(Uuid, Uuid, Uuid)>,
) -> Result<Response, Problem> {
    let (receipt, content) = state
        .receipts
        .get
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
            ReceiptId::from_uuid(receipt_id),
        )
        .await
        .map_err(problem)?;
    Ok(file_response(&receipt, content))
}

/// A small JPEG of a photo receipt, at most 256 pixels wide and high.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/expenses/{expenseId}/receipts/{receiptId}/thumbnail",
    tag = "receipts",
    operation_id = "getReceiptThumbnail",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
        ("receiptId" = Uuid, Path, description = "The receipt's ID"),
    ),
    responses(
        (status = OK, description = "The thumbnail, a JPEG; it never changes", body = ReceiptFile, content_type = "image/jpeg"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, expense or receipt, or the user is not a member; `no_thumbnail`: the receipt has none (HEIC, PDF, or a photo the server could not draw), show the file instead", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_receipt_thumbnail(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id, receipt_id)): PathParams<(Uuid, Uuid, Uuid)>,
) -> Result<Response, Problem> {
    let thumbnail = state
        .receipts
        .get
        .thumbnail(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
            ReceiptId::from_uuid(receipt_id),
        )
        .await
        .map_err(problem)?
        .ok_or_else(|| {
            Problem::not_found_because(
                "no_thumbnail",
                "The receipt has no thumbnail; show its file instead.",
            )
        })?;
    let mut response = thumbnail.into_response();
    let headers = response.headers_mut();
    headers.insert(header::CONTENT_TYPE, HeaderValue::from_static("image/jpeg"));
    protect(headers);
    Ok(response)
}

/// Deletes a receipt.
#[utoipa::path(
    delete,
    path = "/groups/{groupId}/expenses/{expenseId}/receipts/{receiptId}",
    tag = "receipts",
    operation_id = "deleteReceipt",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("expenseId" = Uuid, Path, description = "The expense's ID"),
        ("receiptId" = Uuid, Path, description = "The receipt's ID"),
        VersionQuery,
    ),
    responses(
        (status = NO_CONTENT, description = "The receipt is deleted"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the expenses they recorded or paid", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, expense or receipt, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_receipt(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, expense_id, receipt_id)): PathParams<(Uuid, Uuid, Uuid)>,
    QueryParams(query): QueryParams<VersionQuery>,
) -> Result<StatusCode, Problem> {
    state
        .receipts
        .delete
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            ExpenseId::from_uuid(expense_id),
            ReceiptId::from_uuid(receipt_id),
            query.version,
        )
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// The `Content-Length` the client announced, if any.
fn declared_length(headers: &HeaderMap) -> Option<u64> {
    headers
        .get(header::CONTENT_LENGTH)?
        .to_str()
        .ok()?
        .parse()
        .ok()
}

/// The body, unless it is larger than `max` bytes.
async fn read_limited(body: Body, max: u64) -> Result<Bytes, Problem> {
    let limit = usize::try_from(max).unwrap_or(usize::MAX);
    to_bytes(body, limit).await.map_err(|error| {
        let error = error.into_inner();
        if error.is::<LengthLimitError>() {
            problem(GroupError::ReceiptTooLarge)
        } else {
            Problem::bad_request("incomplete_body", "The upload broke off; send it again.")
        }
    })
}

/// The file as it was uploaded. Browsers show images but run nothing in
/// them, and may keep them: a receipt's file never changes. PDFs are
/// downloaded: browsers' PDF viewers do not run under the sandbox, and
/// without it a PDF could run scripts in the server's origin.
fn file_response(receipt: &Receipt, content: Bytes) -> Response {
    let disposition = match receipt.kind {
        ReceiptType::Pdf => "attachment",
        ReceiptType::Jpeg | ReceiptType::Png | ReceiptType::Heic => "inline",
    };
    let disposition = format!(
        "{disposition}; filename=\"receipt-{}.{}\"",
        receipt.id,
        receipt.kind.extension()
    );
    let mut response = content.into_response();
    let headers = response.headers_mut();
    headers.insert(
        header::CONTENT_TYPE,
        HeaderValue::from_static(receipt.kind.media_type()),
    );
    if let Ok(disposition) = HeaderValue::from_str(&disposition) {
        headers.insert(header::CONTENT_DISPOSITION, disposition);
    }
    if let Ok(etag) = HeaderValue::from_str(&format!("\"{}\"", receipt.hash)) {
        headers.insert(header::ETAG, etag);
    }
    protect(headers);
    response
}

/// Lets browsers keep a file, which never changes, and run nothing in it.
fn protect(headers: &mut HeaderMap) {
    headers.insert(
        header::CACHE_CONTROL,
        HeaderValue::from_static("private, max-age=31536000, immutable"),
    );
    headers.insert(
        header::X_CONTENT_TYPE_OPTIONS,
        HeaderValue::from_static("nosniff"),
    );
    headers.insert(
        header::CONTENT_SECURITY_POLICY,
        HeaderValue::from_static("default-src 'none'; sandbox"),
    );
}

impl From<Receipt> for ReceiptResponse {
    fn from(receipt: Receipt) -> Self {
        Self {
            id: receipt.id.as_uuid(),
            expense_id: receipt.expense.as_uuid(),
            media_type: receipt.kind.media_type().to_owned(),
            size: receipt.size,
            sha256: receipt.hash.to_string(),
            created_by: receipt.created_by.map(domain::MemberId::as_uuid),
            version: receipt.version,
        }
    }
}
