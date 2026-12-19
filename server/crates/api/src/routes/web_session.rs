//! The web app's session (ADR 0002): sign in at the identity provider,
//! come back with a session cookie, sign out again. These routes are
//! top-level browser navigations, so they answer with redirects; failures
//! send the browser to `/?login_error=<reason>` for the web app to show.
//! The provider itself calls the back-channel logout.

use std::time::Duration;

use application::ports::{AuthorizationRequest, LoginError, PendingLogin};
use axum::extract::{Form, Query, State};
use axum::http::header::{CACHE_CONTROL, LOCATION};
use axum::http::{HeaderMap, HeaderValue, StatusCode};
use axum::response::{IntoResponse, Response};
use axum_extra::extract::CookieJar;
use serde::Deserialize;
use uuid::Uuid;

use crate::problem_details::Problem;
use crate::state::AppState;

/// The callback as registered at the identity provider.
pub const CALLBACK_PATH: &str = "/api/v1/auth/callback";

/// Time the user has to sign in at the provider.
const LOGIN_COOKIE_MAX_AGE: Duration = Duration::from_mins(10);
/// Time the user has to add or delete a passkey, which may take signing in and
/// setting up a screen lock first; as long as Keycloak allows.
const PASSKEY_COOKIE_MAX_AGE: Duration = Duration::from_mins(30);
/// Stands in the login cookie in place of the path to return to while the
/// user adds a passkey. Paths start with a slash, so the two cannot be
/// mixed up.
const ADD_PASSKEY_ATTEMPT: &str = "add-passkey";
/// The same while the user deletes one.
const DELETE_PASSKEY_ATTEMPT: &str = "delete-passkey";
/// Longest `return_to` path that is kept.
const MAX_RETURN_PATH_LEN: usize = 512;

#[derive(Deserialize)]
pub struct LoginQuery {
    /// Path in the web app to return to after signing in.
    return_to: Option<String>,
}

/// `GET /api/v1/auth/login`: sends the browser to the provider's sign-in
/// page and remembers the attempt in a short-lived cookie.
pub async fn start_login(
    State(state): State<AppState>,
    Query(query): Query<LoginQuery>,
    jar: CookieJar,
) -> Response {
    let return_to = query
        .return_to
        .as_deref()
        .filter(|path| is_local_path(path))
        .unwrap_or("/");
    let request = match state.start_login.execute().await {
        Ok(request) => request,
        Err(error) => return login_failed(&error, jar),
    };
    let Some(cookie) = state.web.login_cookie(&request.pending.state) else {
        tracing::error!("the sign-in state does not fit into a cookie name");
        return redirect("/?login_error=failed", jar);
    };
    let attempt = cookie.with_value(encode(&request.pending, return_to), LOGIN_COOKIE_MAX_AGE);
    redirect(&request.url, jar.add(attempt))
}

/// `GET /api/v1/auth/add-passkey`: sends the browser to the provider to
/// add a passkey (`OIDC_ADD_PASSKEY_PARAMS`, ADR 0002). The provider asks
/// the user to sign in and to confirm. The way back is the sign-in's
/// callback, which starts no session for this attempt.
pub async fn start_adding_passkey(State(state): State<AppState>, jar: CookieJar) -> Response {
    let request = state.start_login.add_passkey().await;
    let request = request.transpose().unwrap_or_else(|| {
        Err(LoginError::Rejected(
            "OIDC_ADD_PASSKEY_PARAMS is not set".to_owned(),
        ))
    });
    start_passkey_attempt(&state, request, ADD_PASSKEY_ATTEMPT, "failed", jar)
}

#[derive(Deserialize)]
pub struct DeletePasskeyQuery {
    id: Uuid,
}

/// `GET /api/v1/auth/delete-passkey`: sends the browser to the provider,
/// which asks whether to delete the passkey and refuses if it is not the
/// user's. Comes back like `add-passkey`.
pub async fn start_deleting_passkey(
    State(state): State<AppState>,
    Query(query): Query<DeletePasskeyQuery>,
    jar: CookieJar,
) -> Response {
    let request = match state.list_passkeys.deletion(query.id) {
        Some(parameters) => state.start_login.change_passkeys(&parameters).await,
        None => Err(LoginError::Rejected(
            "this server cannot look into accounts at the provider".to_owned(),
        )),
    };
    start_passkey_attempt(
        &state,
        request,
        DELETE_PASSKEY_ATTEMPT,
        "delete_failed",
        jar,
    )
}

/// Sends the browser to the provider and remembers in the login cookie
/// what for; back to the settings with `failed` if that does not work.
fn start_passkey_attempt(
    state: &AppState,
    request: Result<AuthorizationRequest, LoginError>,
    attempt: &str,
    failed: &str,
    jar: CookieJar,
) -> Response {
    let request = match request {
        Ok(request) => request,
        Err(error) => {
            tracing::warn!(%error, attempt, "cannot send the user to change passkeys");
            return passkey_result(failed, jar);
        }
    };
    let Some(cookie) = state.web.login_cookie(&request.pending.state) else {
        tracing::error!("the sign-in state does not fit into a cookie name");
        return passkey_result(failed, jar);
    };
    let cookie = cookie.with_value(encode(&request.pending, attempt), PASSKEY_COOKIE_MAX_AGE);
    redirect(&request.url, jar.add(cookie))
}

/// Back to the settings, which tell the user how it went.
fn passkey_result(result: &str, jar: CookieJar) -> Response {
    redirect(&format!("/settings?passkey={result}#passkeys-title"), jar)
}

#[derive(Deserialize)]
pub struct CallbackQuery {
    code: Option<String>,
    state: Option<String>,
    /// Set instead of `code` when the provider did not sign the user in.
    error: Option<String>,
    /// How adding or deleting a passkey ended at Keycloak: `success`, `cancelled` or
    /// `error`.
    kc_action_status: Option<String>,
}

/// `GET /api/v1/auth/callback`: the provider sends the browser back here.
/// Only the browser that started the attempt has its cookie, so a link
/// with someone else's code cannot sign anyone in. This GET changes state,
/// as the OIDC redirect requires; the attempt's cookie protects it instead
/// of the origin check.
pub async fn finish_login(
    State(state): State<AppState>,
    headers: HeaderMap,
    Query(query): Query<CallbackQuery>,
) -> Response {
    let jar = CookieJar::from_headers(&headers);
    let login_cookie = query
        .state
        .as_deref()
        .and_then(|returned| state.web.login_cookie(returned));
    let attempt = login_cookie
        .as_ref()
        .and_then(|cookie| cookie.read(&headers));
    let jar = match &login_cookie {
        Some(cookie) => jar.remove(cookie.removal()),
        None => jar,
    };
    let attempt = attempt
        .as_deref()
        .zip(query.state.as_deref())
        .and_then(|(value, returned)| decode(returned, value));
    if let Some((pending, ADD_PASSKEY_ATTEMPT)) = &attempt {
        let result = finish_adding_passkey(&state, &headers, &query, pending).await;
        return passkey_result(result, jar);
    }
    if let Some((_, DELETE_PASSKEY_ATTEMPT)) = &attempt {
        // The provider deletes only passkeys of whoever is signed in
        // there, so there is no account to compare and no code to redeem.
        let result = match passkey_outcome(&query) {
            PasskeyOutcome::Done => "deleted",
            PasskeyOutcome::Cancelled => "kept",
            PasskeyOutcome::Failed => "delete_failed",
        };
        return passkey_result(result, jar);
    }
    if let Some(error) = query.error {
        tracing::info!(%error, "the identity provider did not sign the user in");
        let reason = if error == "access_denied" {
            "cancelled"
        } else {
            "failed"
        };
        return redirect(&format!("/?login_error={reason}"), jar);
    }
    let (Some((pending, return_to)), Some(code), Some(returned_state)) =
        (attempt, query.code, query.state.as_deref())
    else {
        tracing::info!("sign-in callback without code or a matching attempt");
        return redirect("/?login_error=failed", jar);
    };

    let session_cookie = state.web.session_cookie();
    let previous = session_cookie.read(&headers);
    let token = match state
        .finish_login
        .execute(&code, returned_state, &pending, previous.as_deref())
        .await
    {
        Ok(token) => token,
        Err(error) => return login_failed(&error, jar),
    };
    let session = session_cookie.with_value(token.as_str(), state.session_lifetime.max_age);
    redirect(return_to, jar.add(session))
}

/// What the provider did about a passkey.
enum PasskeyOutcome {
    Done,
    Cancelled,
    Failed,
}

fn passkey_outcome(query: &CallbackQuery) -> PasskeyOutcome {
    match (query.error.as_deref(), query.kc_action_status.as_deref()) {
        (None, Some("success")) => PasskeyOutcome::Done,
        (Some("access_denied"), _) | (None, Some("cancelled")) => PasskeyOutcome::Cancelled,
        (error, status) => {
            tracing::info!(?error, ?status, "the provider changed no passkey");
            PasskeyOutcome::Failed
        }
    }
}

/// How adding a passkey went, for the settings. The session stays as it
/// is, whoever signed in at the provider.
async fn finish_adding_passkey(
    state: &AppState,
    headers: &HeaderMap,
    query: &CallbackQuery,
    pending: &PendingLogin,
) -> &'static str {
    let code = match (passkey_outcome(query), &query.code) {
        (PasskeyOutcome::Done, Some(code)) => code,
        (PasskeyOutcome::Cancelled, _) => return "cancelled",
        _ => return "failed",
    };
    let Some(session) = state.web.session_cookie().read(headers) else {
        tracing::info!("nobody is signed in any more to compare the passkey's account with");
        return "failed";
    };
    match state
        .finish_adding_passkey
        .execute(code, pending, &session)
        .await
    {
        Ok(true) => "added",
        Ok(false) => "other_account",
        Err(error) => {
            tracing::warn!(%error, "cannot tell whose account the passkey was added to");
            "failed"
        }
    }
}

/// `POST /api/v1/auth/logout`: ends the session and sends the browser on
/// to sign out at the provider, which then returns it to the web app. The
/// origin check runs before (see `origin_check`).
pub async fn logout(State(state): State<AppState>, headers: HeaderMap) -> Response {
    let jar = CookieJar::from_headers(&headers);
    let session_cookie = state.web.session_cookie();
    let Some(token) = session_cookie.read(&headers) else {
        return redirect("/", jar);
    };
    let target = match state.logout.execute(&token).await {
        Ok(url) => url,
        Err(LoginError::ProviderUnavailable(reason)) => {
            tracing::warn!(%reason, "signed out here, but cannot sign out at the identity provider");
            None
        }
        // The session may still be valid: keep the cookie, so signing out
        // can be tried again, instead of pretending it worked.
        Err(error) => {
            tracing::error!(error = ?error, "cannot end the session");
            return Problem::internal().into_response();
        }
    };
    redirect(
        target.as_deref().unwrap_or("/"),
        jar.remove(session_cookie.removal()),
    )
}

#[derive(Deserialize)]
pub struct BackchannelLogout {
    logout_token: String,
}

/// `POST /api/v1/auth/backchannel-logout`: the identity provider ended a
/// user's session and ends the web sessions that began with it (OIDC
/// Back-Channel Logout 1.0). Called by the provider, never by browsers; it
/// carries no session cookie, so the origin check lets it pass.
pub async fn backchannel_logout(
    State(state): State<AppState>,
    Form(form): Form<BackchannelLogout>,
) -> Response {
    let response = match state.end_provider_session.execute(&form.logout_token).await {
        Ok(ended) => {
            tracing::info!(ended, "the identity provider ended a session");
            StatusCode::OK.into_response()
        }
        Err(LoginError::Rejected(reason)) => {
            tracing::warn!(%reason, "refused a back-channel logout");
            Problem::bad_request("invalid_logout_token", "The logout token is not valid.")
                .into_response()
        }
        Err(LoginError::ProviderUnavailable(reason)) => {
            tracing::warn!(%reason, "cannot check a back-channel logout");
            Problem::unavailable().into_response()
        }
        Err(error) => {
            tracing::error!(error = ?error, "cannot end the sessions of a back-channel logout");
            Problem::internal().into_response()
        }
    };
    // Section 2.8: the response must not be cached.
    let mut response = response;
    response
        .headers_mut()
        .insert(CACHE_CONTROL, HeaderValue::from_static("no-store"));
    response
}

/// The browser goes to `location` with a GET (303 See Other), with the
/// cookies changed in `jar`; nothing on the way may be cached.
fn redirect(location: &str, jar: CookieJar) -> Response {
    let Ok(location) = HeaderValue::from_str(location) else {
        tracing::error!("redirect target is not a valid header value");
        return Problem::internal().into_response();
    };
    let mut response = StatusCode::SEE_OTHER.into_response();
    let response_headers = response.headers_mut();
    response_headers.insert(LOCATION, location);
    response_headers.insert(CACHE_CONTROL, HeaderValue::from_static("no-store"));
    (jar, response).into_response()
}

fn login_failed(error: &LoginError, jar: CookieJar) -> Response {
    match error {
        LoginError::Rejected(reason) => {
            tracing::info!(%reason, "sign-in rejected");
            redirect("/?login_error=failed", jar)
        }
        LoginError::ProviderUnavailable(reason) => {
            tracing::warn!(%reason, "cannot reach the identity provider");
            redirect("/?login_error=unavailable", jar)
        }
        LoginError::Storage(error) => {
            tracing::error!(error = ?error, "cannot store the sign-in");
            redirect("/?login_error=failed", jar)
        }
    }
}

/// A path in the web app, so the redirect after signing in can never lead
/// to another site (`//evil.example`, `/\evil.example`). The allowed
/// characters also keep the path cookie-safe.
fn is_local_path(path: &str) -> bool {
    let allowed = |b: u8| b.is_ascii_alphanumeric() || b"-._~/%?=&+:@!$()*".contains(&b);
    path.starts_with('/')
        && !path.starts_with("//")
        && path.len() <= MAX_RETURN_PATH_LEN
        && path.bytes().all(allowed)
}

/// `nonce.verifier.return_to`; the state is in the cookie's name. Nonce and
/// verifier are URL-safe base64 without dots, and the path comes last, so
/// it may contain dots.
fn encode(pending: &PendingLogin, return_to: &str) -> String {
    format!("{}.{}.{return_to}", pending.nonce, pending.code_verifier)
}

fn decode<'v>(state: &str, value: &'v str) -> Option<(PendingLogin, &'v str)> {
    let mut parts = value.splitn(3, '.');
    let mut next = || parts.next().filter(|part| !part.is_empty());
    let pending = PendingLogin {
        state: state.to_owned(),
        nonce: next()?.to_owned(),
        code_verifier: next()?.to_owned(),
    };
    let return_to = next().filter(|path| {
        [ADD_PASSKEY_ATTEMPT, DELETE_PASSKEY_ATTEMPT].contains(path) || is_local_path(path)
    })?;
    Some((pending, return_to))
}

#[cfg(test)]
mod tests;
