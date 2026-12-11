//! `/api/v1/me`: the signed-in user's profile (ADR 0004), and deleting
//! the account (ADR 0004).

use application::policies::AccountApproval;
use application::ports::ProfileUpdate;
use application::use_cases::{AccountDeletion, DeleteAccountError};
use axum::Json;
use axum::extract::State;
use axum::http::HeaderMap;
use axum::response::{IntoResponse, Response};
use axum_extra::extract::CookieJar;
use domain::{Group, PayeeDetails, User};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, SignedInUser};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::{currency, name};
use crate::routes::payment_details::{PaymentDetailsRequest, PaymentDetailsResponse};
use crate::state::AppState;

/// The signed-in user. The e-mail comes from the identity provider; the
/// name, taken from it when the account was created, is the user's own.
#[derive(Debug, Serialize, PartialEq, Eq, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct MeResponse {
    pub id: Uuid,
    pub display_name: String,
    /// Only a verified address; `null` if there is none.
    #[schema(required)]
    pub email: Option<String>,
    /// BCP 47 language tag such as `de` or `en-GB`.
    #[schema(example = "de")]
    pub locale: String,
    #[schema(example = "EUR")]
    pub default_currency: String,
    /// `false` while the account waits for an admin's approval (ADR 0004):
    /// until then, every other request answers 403 `account_pending`,
    /// except signing out and deleting the account.
    pub approved: bool,
    /// Whether the user is an admin of this server, who approves new
    /// accounts.
    pub admin: bool,
    /// Where the user wants to be paid back (ADR 0011). Servers before
    /// 0.1.0-rc.10 do not send it.
    pub payment_details: Option<PaymentDetailsResponse>,
}

/// Changes to the signed-in user's profile; fields left out stay as they
/// are.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateMeRequest {
    /// The name other members see.
    #[serde(default)]
    pub display_name: Option<String>,
    /// Suggested as the base currency of new groups.
    #[serde(default)]
    #[schema(example = "EUR")]
    pub default_currency: Option<String>,
    /// Where the user wants to be paid back; replaces what was saved.
    #[serde(default)]
    pub payment_details: Option<PaymentDetailsRequest>,
}

/// The signed-in user's profile.
#[utoipa::path(
    get,
    path = "/me",
    tag = "users",
    operation_id = "getMe",
    responses(
        (status = OK, description = "The signed-in user", body = MeResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_me(
    State(state): State<AppState>,
    SignedInUser(user): SignedInUser,
) -> Result<Json<MeResponse>, Problem> {
    let details = state
        .get_payee_details
        .own(user.id)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot read the payment details");
            Problem::internal()
        })?;
    Ok(Json(MeResponse::new(
        user,
        &state.account_approval,
        &details,
    )))
}

/// Changes the signed-in user's name, default currency or payment details.
#[utoipa::path(
    patch,
    path = "/me",
    tag = "users",
    operation_id = "updateMe",
    request_body = UpdateMeRequest,
    responses(
        (status = OK, description = "The changed profile", body = MeResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "`account_pending`: the account waits for approval", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_name`, `unknown_currency`, `invalid_paypal_me`, `invalid_iban`, `invalid_account_holder`, `invalid_wero` or `holder_without_iban`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_me(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    JsonBody(request): JsonBody<UpdateMeRequest>,
) -> Result<Json<MeResponse>, Problem> {
    let update = ProfileUpdate {
        display_name: request.display_name.as_deref().map(name).transpose()?,
        default_currency: request
            .default_currency
            .as_deref()
            .map(currency)
            .transpose()?,
    };
    let payee = request
        .payment_details
        .as_ref()
        .map(PaymentDetailsRequest::parse)
        .transpose()?;
    // The payment details first: a failure there leaves the profile as it
    // was, and the request can simply be sent again.
    let details = match payee {
        Some(details) => state.update_payee_details.execute(user.id, details).await,
        None => state.get_payee_details.own(user.id).await,
    }
    .map_err(|error| {
        tracing::error!(error = ?error, "cannot save the payment details");
        Problem::internal()
    })?;
    let user = state
        .update_profile
        .execute(user, update)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot change the profile");
            Problem::internal()
        })?;
    Ok(Json(MeResponse::new(
        user,
        &state.account_approval,
        &details,
    )))
}

/// A group that deleting the account affects.
#[derive(Debug, Serialize, PartialEq, Eq, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AffectedGroupResponse {
    pub id: Uuid,
    pub name: String,
}

/// What deleting the account would do.
#[derive(Debug, Serialize, PartialEq, Eq, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AccountDeletionResponse {
    /// Groups where nobody else has an account; they are deleted. In all
    /// other groups the user stays as a placeholder with their name.
    pub deleted_groups: Vec<AffectedGroupResponse>,
    /// Groups the user is the only owner of, with other members who have
    /// an account. While there are any, the account cannot be deleted:
    /// make another member an owner first.
    pub blocking_groups: Vec<AffectedGroupResponse>,
    /// Whether the account at the identity provider is deleted too;
    /// otherwise the user deletes it there.
    pub provider_account: bool,
}

/// The account is deleted.
#[derive(Debug, Serialize, PartialEq, Eq, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct DeletedAccountResponse {
    /// Whether the account at the identity provider is gone too.
    pub provider_account: bool,
}

/// What deleting the signed-in user's account would do.
#[utoipa::path(
    get,
    path = "/me/deletion",
    tag = "users",
    operation_id = "getAccountDeletion",
    responses(
        (status = OK, description = "What deleting the account would do", body = AccountDeletionResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_account_deletion(
    State(state): State<AppState>,
    SignedInUser(user): SignedInUser,
) -> Result<Json<AccountDeletionResponse>, Problem> {
    let deletion = state
        .delete_account
        .preview(user.id)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot tell what deleting the account would do");
            Problem::internal()
        })?;
    Ok(Json(deletion.into()))
}

/// Deletes the signed-in user's account; it cannot be undone.
#[utoipa::path(
    delete,
    path = "/me",
    tag = "users",
    operation_id = "deleteMe",
    responses(
        (status = OK, description = "The account is deleted; the web session ends", body = DeletedAccountResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`sole_owner`: the user is the only owner of a group with other members who have an account (see `GET /me/deletion`); `group_changed`: a group changed meanwhile, try again", body = ProblemBody, content_type = "application/problem+json"),
        (status = SERVICE_UNAVAILABLE, description = "The identity provider did not delete the account; nothing was deleted", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_me(
    State(state): State<AppState>,
    SignedInUser(user): SignedInUser,
    headers: HeaderMap,
) -> Result<Response, Problem> {
    let deleted = state
        .delete_account
        .execute(user.id)
        .await
        .map_err(|error| match error {
            DeleteAccountError::SoleOwner => Problem::conflict(
                "sole_owner",
                "You are the only owner of a group with other members: make one of them an owner first.",
            ),
            DeleteAccountError::GroupChanged => Problem::conflict(
                "group_changed",
                "One of your groups changed in the meantime; please try again.",
            ),
            DeleteAccountError::ProviderUnavailable(reason) => {
                tracing::warn!(%reason, "cannot delete the account at the identity provider");
                Problem::unavailable()
            }
            DeleteAccountError::Storage(error) => {
                tracing::error!(error = ?error, "cannot delete the account");
                Problem::internal()
            }
        })?;
    // The session is gone with the user; the browser forgets its cookie.
    let jar = CookieJar::from_headers(&headers).remove(state.web.session_cookie().removal());
    let body = Json(DeletedAccountResponse {
        provider_account: deleted.provider_account,
    });
    Ok((jar, body).into_response())
}

impl From<&Group> for AffectedGroupResponse {
    fn from(group: &Group) -> Self {
        Self {
            id: group.id.as_uuid(),
            name: group.name.as_str().to_owned(),
        }
    }
}

impl From<AccountDeletion> for AccountDeletionResponse {
    fn from(deletion: AccountDeletion) -> Self {
        Self {
            deleted_groups: deletion.deleted_groups.iter().map(Into::into).collect(),
            blocking_groups: deletion.blocking_groups.iter().map(Into::into).collect(),
            provider_account: deletion.provider_account,
        }
    }
}

impl MeResponse {
    fn new(user: User, approval: &AccountApproval, details: &PayeeDetails) -> Self {
        Self {
            payment_details: Some(details.into()),
            approved: approval.may_use(&user),
            admin: approval.is_admin(&user),
            id: user.id.as_uuid(),
            display_name: user.display_name,
            email: user.email,
            locale: user.locale,
            default_currency: user.default_currency.code().to_owned(),
        }
    }
}
