//! `/api/v1/admin/accounts`: admins approve or decline accounts waiting
//! for approval (ADR 0004).

use application::ports::PendingAccount;
use application::use_cases::AccountReviewError;
use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use chrono::{DateTime, Utc};
use domain::UserId;
use serde::Serialize;
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::state::AppState;

/// An account waiting for approval.
#[derive(Debug, Serialize, PartialEq, Eq, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PendingAccountResponse {
    pub id: Uuid,
    /// The name from the identity provider.
    pub display_name: String,
    /// The verified address; `null` if the provider has none.
    #[schema(required)]
    pub email: Option<String>,
    /// When the user first signed in to Schplitt.
    pub registered_at: DateTime<Utc>,
}

/// The accounts waiting for approval, oldest first.
#[utoipa::path(
    get,
    path = "/admin/accounts/pending",
    tag = "admin",
    operation_id = "listPendingAccounts",
    responses(
        (status = OK, description = "The accounts waiting", body = Vec<PendingAccountResponse>),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "`forbidden`: only admins review accounts", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_pending_accounts(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
) -> Result<Json<Vec<PendingAccountResponse>>, Problem> {
    let accounts = state
        .account_review
        .list
        .execute(&user)
        .await
        .map_err(review_problem)?;
    Ok(Json(accounts.into_iter().map(Into::into).collect()))
}

/// Approves an account; its user hears of it by mail.
#[utoipa::path(
    post,
    path = "/admin/accounts/{userId}/approve",
    tag = "admin",
    operation_id = "approveAccount",
    params(("userId" = Uuid, Path, description = "The user's ID")),
    responses(
        (status = NO_CONTENT, description = "The account is approved"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "`forbidden`: only admins review accounts", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such account waits for approval", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn approve_account(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(user_id): PathParams<Uuid>,
) -> Result<StatusCode, Problem> {
    state
        .account_review
        .approve
        .execute(&user, UserId::from_uuid(user_id))
        .await
        .map_err(review_problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Declines an account and deletes it like `DELETE /me` does, at the
/// identity provider too where Schplitt may; the identity never gets an
/// account again, and the user hears of it by mail.
#[utoipa::path(
    post,
    path = "/admin/accounts/{userId}/reject",
    tag = "admin",
    operation_id = "rejectAccount",
    params(("userId" = Uuid, Path, description = "The user's ID")),
    responses(
        (status = NO_CONTENT, description = "The account is declined and deleted"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "`forbidden`: only admins review accounts", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such account waits for approval", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`account_in_groups`: the user is the only owner of a group with other members, so the account cannot be deleted; it stays declined", body = ProblemBody, content_type = "application/problem+json"),
        (status = SERVICE_UNAVAILABLE, description = "The identity provider did not delete the account; nothing was deleted", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn reject_account(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(user_id): PathParams<Uuid>,
) -> Result<StatusCode, Problem> {
    state
        .account_review
        .reject
        .execute(&user, UserId::from_uuid(user_id))
        .await
        .map_err(review_problem)?;
    Ok(StatusCode::NO_CONTENT)
}

fn review_problem(error: AccountReviewError) -> Problem {
    match error {
        AccountReviewError::Forbidden => Problem::forbidden("Only admins review accounts."),
        AccountReviewError::NotWaiting => Problem::not_found(),
        AccountReviewError::InGroups => Problem::conflict(
            "account_in_groups",
            "The user is the only owner of a group with other members, so the account cannot be deleted.",
        ),
        AccountReviewError::ProviderUnavailable(reason) => {
            tracing::warn!(%reason, "cannot delete the account at the identity provider");
            Problem::unavailable()
        }
        AccountReviewError::Storage(error) => {
            tracing::error!(error = ?error, "cannot review the account");
            Problem::internal()
        }
    }
}

impl From<PendingAccount> for PendingAccountResponse {
    fn from(account: PendingAccount) -> Self {
        Self {
            id: account.user.id.as_uuid(),
            display_name: account.user.display_name,
            email: account.user.email,
            registered_at: account.registered_at,
        }
    }
}
