//! Who is calling: the `CurrentUser` and `SignedInUser` extractors for
//! bearer tokens (mobile apps) and session cookies (web app).

use application::ports::{AuthError, TokenVerifier, VerifiedIdentity};
use axum::extract::FromRequestParts;
use axum::http::HeaderMap;
use axum::http::header::AUTHORIZATION;
use axum::http::request::Parts;
use domain::User;

use crate::problem_details::Problem;
use crate::state::AppState;

/// The authenticated user, created on the first request, who may use
/// Schplitt. Handlers that take it reject anonymous requests with 401, and
/// users whose account waits for approval with 403 `account_pending`
/// (ADR 0004).
pub struct CurrentUser(pub User);

impl FromRequestParts<AppState> for CurrentUser {
    type Rejection = Problem;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, Problem> {
        let SignedInUser(user) = SignedInUser::from_request_parts(parts, state).await?;
        if !state.account_approval.may_use(&user) {
            return Err(Problem::account_pending());
        }
        Ok(Self(user))
    }
}

/// Any authenticated user, also one whose account waits for approval: for
/// the few handlers such a user needs, like reading their own profile or
/// deleting the account.
pub struct SignedInUser(pub User);

impl FromRequestParts<AppState> for SignedInUser {
    type Rejection = Problem;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, Problem> {
        match bearer_token(&parts.headers) {
            Some(token) => from_bearer_token(state.verifier.as_ref(), token, state).await,
            None => from_session_cookie(parts, state).await,
        }
        .map(Self)
    }
}

/// The user behind an access token of the app.
async fn from_bearer_token(
    verifier: &dyn TokenVerifier,
    token: &str,
    state: &AppState,
) -> Result<User, Problem> {
    let identity = verifier.verify(token).await.map_err(auth_problem)?;
    identify(&identity, state).await
}

/// 401 `invalid_token` for a token the provider did not issue, 503 if it
/// cannot be checked.
pub(crate) fn auth_problem(error: AuthError) -> Problem {
    match error {
        AuthError::InvalidToken(reason) => {
            // The reason helps debugging; the token itself is never logged.
            tracing::debug!(%reason, "rejected access token");
            Problem::invalid_token()
        }
        AuthError::ProviderUnavailable(reason) => {
            tracing::warn!(%reason, "cannot verify access tokens");
            Problem::unavailable()
        }
    }
}

/// The user behind a verified token, created the first time: for the
/// app's tokens and for AI agents' at the MCP endpoint (ADR 0012).
pub(crate) async fn identify(
    identity: &VerifiedIdentity,
    state: &AppState,
) -> Result<User, Problem> {
    state
        .identify_user
        .execute(identity)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot load the current user");
            Problem::internal()
        })?
        // An admin declined the account (ADR 0004); the token is still
        // valid, but nobody is behind it any more.
        .ok_or_else(Problem::invalid_token)
}

/// Requests that change something must also come from the web app itself;
/// `origin_check` refuses the others before they get here.
async fn from_session_cookie(parts: &Parts, state: &AppState) -> Result<User, Problem> {
    let token = state
        .web
        .session_cookie()
        .read(&parts.headers)
        .ok_or_else(Problem::unauthenticated)?;
    state
        .authenticate_session
        .execute(&token)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot look up the session");
            Problem::internal()
        })?
        .ok_or_else(Problem::unauthenticated)
}

/// The token from `Authorization: Bearer <token>`; the scheme is
/// case-insensitive (RFC 9110).
pub(crate) fn bearer_token(headers: &HeaderMap) -> Option<&str> {
    let value = headers.get(AUTHORIZATION)?.to_str().ok()?;
    let (scheme, token) = value.split_once(' ')?;
    let token = token.trim();
    (scheme.eq_ignore_ascii_case("bearer") && !token.is_empty()).then_some(token)
}
