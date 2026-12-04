//! `/api/v1/groups/{groupId}/payments`: money one member gave another,
//! e.g. to settle a balance (ADR 0005).

use application::ports::PaymentPage;
use axum::Json;
use axum::extract::State;
use axum::http::{StatusCode, header};
use axum::response::IntoResponse;
use chrono::NaiveDate;
use domain::{GroupId, MemberId, Money, Payment, PaymentDetails, PaymentId};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams, QueryParams};
use crate::page::{self, PageQuery};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::expense::{ExchangeRateSource, date, exchange_rate, note};
use crate::routes::group::{VersionQuery, currency, problem};
use crate::state::AppState;

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreatePaymentRequest {
    /// Who paid. May be a member who was removed, to settle what they
    /// left behind.
    pub from_member_id: Uuid,
    /// Who received it; another member, also one who was removed.
    pub to_member_id: Uuid,
    /// In minor units of `currency`: 1 to 10^12.
    #[schema(example = 3000)]
    pub amount: i64,
    /// ISO 4217 code.
    #[schema(example = "EUR")]
    pub currency: String,
    /// Only if `currency` is not the group's base currency; a decimal
    /// string as for expenses. Left out, the payment gets the ECB
    /// reference rate of `paidOn`, as expenses do.
    #[serde(default)]
    #[schema(example = "1.0712")]
    pub exchange_rate: Option<String>,
    pub paid_on: NaiveDate,
    /// Up to 2000 characters; may span lines.
    #[serde(default)]
    pub note: Option<String>,
}

/// The whole payment; fields left out are cleared as when creating one.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdatePaymentRequest {
    /// The version the change is based on.
    pub version: i64,
    pub from_member_id: Uuid,
    pub to_member_id: Uuid,
    pub amount: i64,
    pub currency: String,
    #[serde(default)]
    pub exchange_rate: Option<String>,
    pub paid_on: NaiveDate,
    #[serde(default)]
    pub note: Option<String>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PaymentResponse {
    pub id: Uuid,
    pub from_member_id: Uuid,
    pub to_member_id: Uuid,
    /// In minor units of `currency`.
    pub amount: i64,
    #[schema(example = "EUR")]
    pub currency: String,
    /// Set for payments in a foreign currency.
    pub exchange_rate: Option<String>,
    pub rate_source: Option<ExchangeRateSource>,
    /// The amount in minor units of the group's base currency, converted
    /// once when the payment was saved.
    pub base_amount: i64,
    pub paid_on: NaiveDate,
    pub note: Option<String>,
    /// The member who recorded it, also after they left; `null` once
    /// their account is deleted.
    pub created_by: Option<Uuid>,
    /// Send it back when changing or deleting the payment.
    pub version: i64,
}

/// A page of a group's payments.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PaymentPageResponse {
    /// Newest first: by `paidOn`, then by ID.
    pub payments: Vec<PaymentResponse>,
    /// Pass it as `cursor` to get the next page; `null` on the last one.
    pub next_cursor: Option<String>,
}

/// The group's payments, newest first, page by page.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/payments",
    tag = "payments",
    operation_id = "listPayments",
    params(("groupId" = Uuid, Path, description = "The group's ID"), PageQuery),
    responses(
        (status = OK, description = "A page of payments", body = PaymentPageResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_limit` or `invalid_cursor`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_payments(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    QueryParams(query): QueryParams<PageQuery>,
) -> Result<Json<PaymentPageResponse>, Problem> {
    let (size, after) = query.parse()?;
    let page = state
        .payments
        .list
        .execute(user.id, GroupId::from_uuid(group_id), after, size)
        .await
        .map_err(problem)?;
    Ok(Json(page.into()))
}

/// Records a payment; every member may, also between others.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/payments",
    tag = "payments",
    operation_id = "createPayment",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = CreatePaymentRequest,
    responses(
        (status = CREATED, description = "The new payment", body = PaymentResponse,
            headers(("Location" = String, description = "The payment's URL"))),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`base_currency_changed`: the group's base currency changed in the meantime", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`same_member`, `unknown_member`, `invalid_date`, `invalid_amount`, `unknown_currency`, `exchange_rate_required`, `exchange_rate_not_allowed`, `invalid_exchange_rate` or `invalid_note`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn create_payment(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<CreatePaymentRequest>,
) -> Result<impl IntoResponse, Problem> {
    let details = PaymentFields::from(request).details()?;
    let payment = state
        .payments
        .add
        .execute(user.id, GroupId::from_uuid(group_id), None, &details)
        .await
        .map_err(problem)?;
    let location = format!("/api/v1/groups/{group_id}/payments/{}", payment.id);
    Ok((
        StatusCode::CREATED,
        [(header::LOCATION, location)],
        Json(PaymentResponse::from(payment)),
    ))
}

/// One payment of the group.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/payments/{paymentId}",
    tag = "payments",
    operation_id = "getPayment",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("paymentId" = Uuid, Path, description = "The payment's ID"),
    ),
    responses(
        (status = OK, description = "The payment", body = PaymentResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or payment, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_payment(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, payment_id)): PathParams<(Uuid, Uuid)>,
) -> Result<Json<PaymentResponse>, Problem> {
    let payment = state
        .payments
        .get
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            PaymentId::from_uuid(payment_id),
        )
        .await
        .map_err(problem)?;
    Ok(Json(payment.into()))
}

/// Replaces a payment as a whole.
#[utoipa::path(
    put,
    path = "/groups/{groupId}/payments/{paymentId}",
    tag = "payments",
    operation_id = "updatePayment",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("paymentId" = Uuid, Path, description = "The payment's ID"),
    ),
    request_body = UpdatePaymentRequest,
    responses(
        (status = OK, description = "The changed payment", body = PaymentResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the payments they recorded, sent or received", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or payment, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the payment; `base_currency_changed`", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "As for creating a payment", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_payment(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, payment_id)): PathParams<(Uuid, Uuid)>,
    JsonBody(request): JsonBody<UpdatePaymentRequest>,
) -> Result<Json<PaymentResponse>, Problem> {
    let version = request.version;
    let details = PaymentFields::from(request).details()?;
    let payment = state
        .payments
        .update
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            PaymentId::from_uuid(payment_id),
            version,
            &details,
        )
        .await
        .map_err(problem)?;
    Ok(Json(payment.into()))
}

/// Deletes a payment.
#[utoipa::path(
    delete,
    path = "/groups/{groupId}/payments/{paymentId}",
    tag = "payments",
    operation_id = "deletePayment",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("paymentId" = Uuid, Path, description = "The payment's ID"),
        VersionQuery,
    ),
    responses(
        (status = NO_CONTENT, description = "The payment is deleted"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members delete only the payments they recorded, sent or received", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or payment, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the payment", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_payment(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, payment_id)): PathParams<(Uuid, Uuid)>,
    QueryParams(query): QueryParams<VersionQuery>,
) -> Result<StatusCode, Problem> {
    state
        .payments
        .delete
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            PaymentId::from_uuid(payment_id),
            query.version,
        )
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// The fields that creating and replacing a payment share.
pub(crate) struct PaymentFields {
    from_member_id: Uuid,
    to_member_id: Uuid,
    amount: i64,
    currency: String,
    exchange_rate: Option<String>,
    paid_on: NaiveDate,
    note: Option<String>,
}

impl From<CreatePaymentRequest> for PaymentFields {
    fn from(request: CreatePaymentRequest) -> Self {
        Self {
            from_member_id: request.from_member_id,
            to_member_id: request.to_member_id,
            amount: request.amount,
            currency: request.currency,
            exchange_rate: request.exchange_rate,
            paid_on: request.paid_on,
            note: request.note,
        }
    }
}

impl From<UpdatePaymentRequest> for PaymentFields {
    fn from(request: UpdatePaymentRequest) -> Self {
        Self {
            from_member_id: request.from_member_id,
            to_member_id: request.to_member_id,
            amount: request.amount,
            currency: request.currency,
            exchange_rate: request.exchange_rate,
            paid_on: request.paid_on,
            note: request.note,
        }
    }
}

impl PaymentFields {
    /// Parses the fields into domain values; the use case checks the
    /// amount, the rate and the members.
    pub(crate) fn details(self) -> Result<PaymentDetails, Problem> {
        Ok(PaymentDetails {
            from: MemberId::from_uuid(self.from_member_id),
            to: MemberId::from_uuid(self.to_member_id),
            amount: Money::new(self.amount, currency(&self.currency)?),
            rate: exchange_rate(self.exchange_rate.as_deref())?,
            paid_on: date(self.paid_on)?,
            note: note(self.note.as_deref())?,
        })
    }
}

impl From<PaymentPage> for PaymentPageResponse {
    fn from(page: PaymentPage) -> Self {
        Self {
            payments: page.items.into_iter().map(Into::into).collect(),
            next_cursor: page.next.as_ref().map(page::format),
        }
    }
}

impl From<Payment> for PaymentResponse {
    fn from(payment: Payment) -> Self {
        let details = payment.details;
        Self {
            id: payment.id.as_uuid(),
            from_member_id: details.from.as_uuid(),
            to_member_id: details.to.as_uuid(),
            amount: details.amount.minor(),
            currency: details.amount.currency().code().to_owned(),
            exchange_rate: details.rate.map(|rate| rate.value.to_string()),
            rate_source: details.rate.map(|rate| rate.source.into()),
            base_amount: payment.base_amount.minor(),
            paid_on: details.paid_on,
            note: details.note.map(|note| note.as_str().to_owned()),
            created_by: payment.created_by.map(MemberId::as_uuid),
            version: payment.version,
        }
    }
}
