//! `/api/v1/me/linked-accounts`: the accounts at other login providers,
//! such as Google, the user can sign in with (ADR 0002). Linking one goes
//! through the identity provider (`web_session`, or the app's browser).

use std::collections::BTreeMap;

use application::use_cases::{FRESH_SIGN_IN, LinkedAccount, LinkedAccountError, LinkedAccounts};
use axum::Json;
use axum::extract::State;
use axum::http::{HeaderMap, StatusCode};
use serde::Serialize;
use utoipa::ToSchema;

use crate::extractors::{CurrentUser, PathParams, auth_problem, bearer_token};
use crate::problem_details::{Problem, ProblemBody};
use crate::state::AppState;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct LinkedAccountResponse {
    /// The login provider's name in requests.
    #[schema(example = "google")]
    pub provider: String,
    /// Its name for people.
    #[schema(example = "Google")]
    pub name: String,
    /// Whether an account there is linked.
    pub linked: bool,
    /// What the linked account is called, often an e-mail address.
    #[schema(required)]
    pub account: Option<String>,
    /// Whether it can be unlinked: not if it is the only way to sign in.
    pub can_unlink: bool,
    /// Parameters to add to an authorization request in which the identity
    /// provider links an account. The web app opens
    /// `/api/v1/auth/link-account?provider=<provider>` instead.
    pub link_parameters: BTreeMap<String, String>,
    /// Parameters to add to an authorization request whose access token may
    /// unlink the account: they make the identity provider ask the user to
    /// sign in again, unless they just did.
    pub unlink_parameters: BTreeMap<String, String>,
}

/// What makes the identity provider ask for a new sign-in, unless the last
/// one is recent enough to unlink an account (OIDC Core 3.1.2.1).
pub(super) fn fresh_sign_in() -> (&'static str, String) {
    ("max_age", FRESH_SIGN_IN.as_secs().to_string())
}

/// The login providers people can use here, with the signed-in user's
/// accounts.
#[utoipa::path(
    get,
    path = "/me/linked-accounts",
    tag = "users",
    operation_id = "listLinkedAccounts",
    responses(
        (status = OK, description = "Every login provider, linked or not; empty if there is none", body = Vec<LinkedAccountResponse>),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "This server cannot look into accounts at the identity provider", body = ProblemBody, content_type = "application/problem+json"),
        (status = SERVICE_UNAVAILABLE, description = "The identity provider does not answer", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_linked_accounts(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
) -> Result<Json<Vec<LinkedAccountResponse>>, Problem> {
    let accounts = state.linked_accounts.list(user.id).await.map_err(problem)?;
    Ok(Json(
        accounts
            .into_iter()
            .filter_map(|account| LinkedAccountResponse::new(account, &state.linked_accounts))
            .collect(),
    ))
}

/// Unlinks the account of a login provider. Only with an access token from
/// a sign-in at most five minutes old (`unlinkParameters`); the web app posts
/// to `/api/v1/auth/unlink-account` instead.
#[utoipa::path(
    delete,
    path = "/me/linked-accounts/{provider}",
    tag = "users",
    operation_id = "unlinkAccount",
    params(("provider" = String, Path, description = "The login provider, as `provider` names it")),
    responses(
        (status = NO_CONTENT, description = "Unlinked"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "`stale_sign_in`: the token does not come from a recent sign-in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such account is linked, or this server cannot look into accounts at the identity provider", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`last_sign_in_method`: the user could not sign in any more", body = ProblemBody, content_type = "application/problem+json"),
        (status = SERVICE_UNAVAILABLE, description = "The identity provider does not answer", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn unlink_account(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(provider): PathParams<String>,
    headers: HeaderMap,
) -> Result<StatusCode, Problem> {
    // A session cookie does not tell when the user signed in.
    let authenticated_at = match bearer_token(&headers) {
        Some(token) => {
            let identity = state.verifier.verify(token).await.map_err(auth_problem)?;
            identity.authenticated_at
        }
        None => None,
    };
    state
        .linked_accounts
        .unlink(user.id, &provider, authenticated_at)
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

fn problem(error: LinkedAccountError) -> Problem {
    match error {
        LinkedAccountError::Unknown | LinkedAccountError::NotLinked => Problem::not_found(),
        LinkedAccountError::LastSignInMethod => Problem::conflict(
            "last_sign_in_method",
            "Without this account, the user could not sign in any more.",
        ),
        LinkedAccountError::StaleSignIn => Problem::stale_sign_in(),
        LinkedAccountError::Provider(error) => {
            tracing::warn!(%error, "cannot read or change linked accounts at the identity provider");
            Problem::unavailable()
        }
        LinkedAccountError::Storage(error) => {
            tracing::error!(error = ?error, "cannot tell whose linked accounts to read");
            Problem::internal()
        }
    }
}

impl LinkedAccountResponse {
    fn new(account: LinkedAccount, accounts: &LinkedAccounts) -> Option<Self> {
        let linking = accounts.linking(&account.provider)?;
        let (name, value) = fresh_sign_in();
        Some(Self {
            link_parameters: linking.pairs().iter().cloned().collect(),
            unlink_parameters: BTreeMap::from([(name.to_owned(), value)]),
            provider: account.provider,
            name: account.name,
            linked: account.linked,
            account: account.account,
            can_unlink: account.can_unlink,
        })
    }
}
