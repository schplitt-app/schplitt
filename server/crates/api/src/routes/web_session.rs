//! The web app's session (ADR 0002): sign in at the identity provider,
//! come back with a session cookie, sign out again. These routes are
//! top-level browser navigations, so they answer with redirects; failures
//! send the browser to `/?login_error=<reason>` for the web app to show.
//! The provider itself calls the back-channel logout.

use std::time::{Duration, SystemTime};

use application::ports::{
    AccountAction, AuthorizationParameters, AuthorizationRequest, LoginError, PendingLogin,
    is_login_provider_alias,
};
use application::use_cases::LinkedAccountError;
use axum::extract::{Form, Query, State};
use axum::http::header::{CACHE_CONTROL, LOCATION};
use axum::http::{HeaderMap, HeaderValue, StatusCode};
use axum::response::{IntoResponse, Response};
use axum_extra::extract::CookieJar;
use serde::Deserialize;
use uuid::Uuid;

use crate::problem_details::Problem;
use crate::routes::linked_account::fresh_sign_in;
use crate::state::AppState;

/// The callback as registered at the identity provider.
pub const CALLBACK_PATH: &str = "/api/v1/auth/callback";

/// Time the user has to sign in at the provider.
const LOGIN_COOKIE_MAX_AGE: Duration = Duration::from_mins(10);
/// Time the user has to change something about their account, such as
/// adding a passkey, which may take signing in and setting up a screen lock
/// first; as long as Keycloak allows.
const ACCOUNT_COOKIE_MAX_AGE: Duration = Duration::from_mins(30);
const UNLINK_ACCOUNT: &str = "unlink-account";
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

/// What the browser is at the provider for, other than signing in. It
/// stands in the login cookie in place of the path to return to. Paths
/// start with a slash, so the two cannot be mixed up.
#[derive(Debug, Clone, PartialEq, Eq)]
enum AccountAttempt {
    Change(AccountAction),
    DeletePasskey,
    DeleteTotp,
    LinkAccount,
    /// The user signs in again to unlink the account of this login
    /// provider; the server does it once they are back.
    UnlinkAccount(String),
}

impl AccountAttempt {
    const fn name(&self) -> &'static str {
        match self {
            Self::Change(AccountAction::AddPasskey) => "add-passkey",
            Self::Change(AccountAction::ChangePassword) => "change-password",
            Self::Change(AccountAction::ChangeEmail) => "change-email",
            Self::Change(AccountAction::AddTotp) => "add-totp",
            Self::DeletePasskey => "delete-passkey",
            Self::DeleteTotp => "delete-totp",
            Self::LinkAccount => "link-account",
            Self::UnlinkAccount(_) => UNLINK_ACCOUNT,
        }
    }

    fn cookie_value(&self) -> String {
        match self {
            Self::UnlinkAccount(provider) => format!("{UNLINK_ACCOUNT}:{provider}"),
            other => other.name().to_owned(),
        }
    }

    fn from_cookie(value: &str) -> Option<Self> {
        Some(match value {
            "add-passkey" => Self::Change(AccountAction::AddPasskey),
            "change-password" => Self::Change(AccountAction::ChangePassword),
            "change-email" => Self::Change(AccountAction::ChangeEmail),
            "add-totp" => Self::Change(AccountAction::AddTotp),
            "delete-passkey" => Self::DeletePasskey,
            "delete-totp" => Self::DeleteTotp,
            "link-account" => Self::LinkAccount,
            other => {
                let provider = other.strip_prefix(UNLINK_ACCOUNT)?.strip_prefix(':')?;
                if !is_login_provider_alias(provider) {
                    return None;
                }
                Self::UnlinkAccount(provider.to_owned())
            }
        })
    }

    /// Back to the settings, which tell the user how it went. Passkeys
    /// came first and keep their own address, which older web apps know.
    fn finish(&self, result: AccountResult, jar: CookieJar) -> Response {
        let location = match (self, result) {
            (Self::Change(AccountAction::AddPasskey), _) => {
                let result = match result {
                    AccountResult::Done => "added",
                    other => other.name(),
                };
                format!("/settings?passkey={result}#passkeys-title")
            }
            (Self::DeletePasskey, _) => {
                let result = match result {
                    AccountResult::Done => "deleted",
                    AccountResult::Cancelled => "kept",
                    _ => "delete_failed",
                };
                format!("/settings?passkey={result}#passkeys-title")
            }
            _ => format!(
                "/settings?action={}&result={}#security",
                self.name(),
                result.name()
            ),
        };
        redirect(&location, jar)
    }
}

/// How an [`AccountAttempt`] ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum AccountResult {
    Done,
    Cancelled,
    Failed,
    /// Done, but for the account the browser was signed in to at the
    /// provider, which is not the user's here.
    OtherAccount,
    /// Not unlinked: the user could not sign in any more.
    LastSignInMethod,
}

impl AccountResult {
    const fn name(self) -> &'static str {
        match self {
            Self::Done => "done",
            Self::Cancelled => "cancelled",
            Self::Failed => "failed",
            Self::OtherAccount => "other_account",
            Self::LastSignInMethod => "last_sign_in_method",
        }
    }
}

/// `GET /api/v1/auth/add-passkey`: sends the browser to the provider to
/// add a passkey (`OIDC_ADD_PASSKEY_PARAMS`, ADR 0002). The provider asks
/// the user to sign in and to confirm. The way back is the sign-in's
/// callback, which starts no session for this attempt.
pub async fn start_adding_passkey(state: State<AppState>, jar: CookieJar) -> Response {
    start_changing(state, AccountAction::AddPasskey, jar).await
}

/// `GET /api/v1/auth/change-password`: the same to change the password, or
/// to set the first one (`OIDC_CHANGE_PASSWORD_PARAMS`).
pub async fn start_changing_password(state: State<AppState>, jar: CookieJar) -> Response {
    start_changing(state, AccountAction::ChangePassword, jar).await
}

/// `GET /api/v1/auth/change-email`: the same to change the e-mail address
/// (`OIDC_CHANGE_EMAIL_PARAMS`). Keycloak keeps the browser and has the
/// new address confirmed by mail first, so most do not come back.
pub async fn start_changing_email(state: State<AppState>, jar: CookieJar) -> Response {
    start_changing(state, AccountAction::ChangeEmail, jar).await
}

/// `GET /api/v1/auth/add-totp`: the same to add an authenticator app
/// (`OIDC_ADD_TOTP_PARAMS`).
pub async fn start_adding_totp(state: State<AppState>, jar: CookieJar) -> Response {
    start_changing(state, AccountAction::AddTotp, jar).await
}

async fn start_changing(
    State(state): State<AppState>,
    action: AccountAction,
    jar: CookieJar,
) -> Response {
    let request = state.start_login.action(action).await;
    let request = request.transpose().unwrap_or_else(|| {
        Err(LoginError::Rejected(
            "this server has no parameters for it (OIDC_*_PARAMS)".to_owned(),
        ))
    });
    start_account_attempt(&state, request, &AccountAttempt::Change(action), jar)
}

#[derive(Deserialize)]
pub struct DeleteCredentialQuery {
    id: Uuid,
}

/// `GET /api/v1/auth/delete-passkey`: sends the browser to the provider,
/// which asks whether to delete the passkey and refuses if it is not the
/// user's. Comes back like `add-passkey`.
pub async fn start_deleting_passkey(
    state: State<AppState>,
    query: Query<DeleteCredentialQuery>,
    jar: CookieJar,
) -> Response {
    start_deleting(state, query, AccountAttempt::DeletePasskey, jar).await
}

/// `GET /api/v1/auth/delete-totp`: the same for an authenticator app.
pub async fn start_deleting_totp(
    state: State<AppState>,
    query: Query<DeleteCredentialQuery>,
    jar: CookieJar,
) -> Response {
    start_deleting(state, query, AccountAttempt::DeleteTotp, jar).await
}

async fn start_deleting(
    State(state): State<AppState>,
    Query(query): Query<DeleteCredentialQuery>,
    attempt: AccountAttempt,
    jar: CookieJar,
) -> Response {
    let request = match state.list_credentials.deletion(query.id) {
        Some(parameters) => state.start_login.with_parameters(&parameters).await,
        None => Err(LoginError::Rejected(
            "this server cannot look into accounts at the provider".to_owned(),
        )),
    };
    start_account_attempt(&state, request, &attempt, jar)
}

#[derive(Deserialize)]
pub struct LoginProviderQuery {
    /// The login provider, as `GET /api/v1/me/linked-accounts` names it.
    provider: String,
}

/// `GET /api/v1/auth/link-account`: sends the browser to the provider to
/// link an account of a login provider, such as Google. The provider asks
/// first. Comes back like `add-passkey`.
pub async fn start_linking_account(
    State(state): State<AppState>,
    Query(query): Query<LoginProviderQuery>,
    jar: CookieJar,
) -> Response {
    let request = match state.linked_accounts.linking(&query.provider) {
        Some(parameters) => state.start_login.with_parameters(&parameters).await,
        None => Err(LoginError::Rejected(
            "this server cannot link accounts of this login provider".to_owned(),
        )),
    };
    start_account_attempt(&state, request, &AccountAttempt::LinkAccount, jar)
}

/// `POST /api/v1/auth/unlink-account`: sends the browser to the provider to
/// sign in again, unless the user just did; the callback then unlinks the
/// account. Nobody asks the user after this, so only the web app itself may
/// start it. The origin check of every route does not see to that: it lets
/// requests without the session cookie pass, as another site's form is.
pub async fn start_unlinking_account(
    State(state): State<AppState>,
    headers: HeaderMap,
    jar: CookieJar,
    Form(form): Form<LoginProviderQuery>,
) -> Response {
    if !state.web.is_same_origin(&headers) {
        return Problem::cross_origin().into_response();
    }
    if !is_login_provider_alias(&form.provider) {
        return Problem::not_found().into_response();
    }
    let (name, value) = fresh_sign_in();
    let parameters = AuthorizationParameters::new(name, &value);
    let request = state.start_login.with_parameters(&parameters).await;
    let attempt = AccountAttempt::UnlinkAccount(form.provider);
    start_account_attempt(&state, request, &attempt, jar)
}

/// Sends the browser to the provider and remembers in the login cookie
/// what for; back to the settings if that does not work.
fn start_account_attempt(
    state: &AppState,
    request: Result<AuthorizationRequest, LoginError>,
    attempt: &AccountAttempt,
    jar: CookieJar,
) -> Response {
    let request = match request {
        Ok(request) => request,
        Err(error) => {
            tracing::warn!(%error, attempt = attempt.name(), "cannot send the user to the provider");
            return attempt.finish(AccountResult::Failed, jar);
        }
    };
    let Some(cookie) = state.web.login_cookie(&request.pending.state) else {
        tracing::error!("the sign-in state does not fit into a cookie name");
        return attempt.finish(AccountResult::Failed, jar);
    };
    let cookie = cookie.with_value(
        encode(&request.pending, &attempt.cookie_value()),
        ACCOUNT_COOKIE_MAX_AGE,
    );
    redirect(&request.url, jar.add(cookie))
}

#[derive(Deserialize)]
pub struct CallbackQuery {
    code: Option<String>,
    state: Option<String>,
    /// Set instead of `code` when the provider did not sign the user in.
    error: Option<String>,
    /// How a change to the account ended at Keycloak: `success`,
    /// `cancelled` or `error`.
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
    if let Some((pending, value)) = &attempt
        && let Some(account) = AccountAttempt::from_cookie(value)
    {
        let result = finish_account_attempt(&state, &headers, &query, pending, &account).await;
        return account.finish(result, jar);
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

/// What the provider says about a change to the account.
fn provider_result(query: &CallbackQuery) -> AccountResult {
    match (query.error.as_deref(), query.kc_action_status.as_deref()) {
        (None, Some("success")) => AccountResult::Done,
        (Some("access_denied"), _) | (None, Some("cancelled")) => AccountResult::Cancelled,
        (error, status) => {
            tracing::info!(?error, ?status, "the provider changed nothing");
            AccountResult::Failed
        }
    }
}

/// How the attempt went. The session stays as it is, whoever signed in at
/// the provider.
async fn finish_account_attempt(
    state: &AppState,
    headers: &HeaderMap,
    query: &CallbackQuery,
    pending: &PendingLogin,
    attempt: &AccountAttempt,
) -> AccountResult {
    let said = match attempt {
        // The provider only signed the user in.
        AccountAttempt::UnlinkAccount(_) if query.error.is_none() => AccountResult::Done,
        _ => provider_result(query),
    };
    // The provider deletes only what belongs to whoever is signed in
    // there, so there is no account to compare.
    if said != AccountResult::Done
        || matches!(
            attempt,
            AccountAttempt::DeletePasskey | AccountAttempt::DeleteTotp
        )
    {
        return said;
    }
    let Some(code) = &query.code else {
        return AccountResult::Failed;
    };
    let Some(session) = state.web.session_cookie().read(headers) else {
        tracing::info!("nobody is signed in any more to compare the changed account with");
        return AccountResult::Failed;
    };
    let sign_in = match state
        .finish_account_action
        .execute(code, pending, &session)
        .await
    {
        Ok(sign_in) => sign_in,
        Err(error) => {
            tracing::warn!(%error, "cannot tell whose account was changed");
            return AccountResult::Failed;
        }
    };
    match (sign_in.own, attempt) {
        (Some(true), AccountAttempt::UnlinkAccount(provider)) => {
            unlink(state, &session, provider, sign_in.authenticated_at).await
        }
        (Some(false), _) => AccountResult::OtherAccount,
        // With these two, the provider offers to end the account's other
        // sessions, and so ended the one here (back-channel logout): then
        // the change was for its user.
        (Some(true), _)
        | (
            None,
            AccountAttempt::Change(AccountAction::ChangePassword | AccountAction::ChangeEmail),
        ) => AccountResult::Done,
        (None, _) => {
            tracing::info!("the session to compare the changed account with is over");
            AccountResult::Failed
        }
    }
}

/// Unlinks the account of the session's user, who just signed in at the
/// provider.
async fn unlink(
    state: &AppState,
    session: &str,
    provider: &str,
    authenticated_at: Option<SystemTime>,
) -> AccountResult {
    let user = match state.authenticate_session.execute(session).await {
        // Those who wait for approval have no settings (ADR 0004).
        Ok(Some(user)) if state.account_approval.may_use(&user) => user,
        Ok(_) => return AccountResult::Failed,
        Err(error) => {
            tracing::error!(error = ?error, "cannot look up the session");
            return AccountResult::Failed;
        }
    };
    match state
        .linked_accounts
        .unlink(user.id, provider, authenticated_at)
        .await
    {
        // Unlinked already, e.g. in another tab.
        Ok(()) | Err(LinkedAccountError::NotLinked) => AccountResult::Done,
        Err(LinkedAccountError::LastSignInMethod) => AccountResult::LastSignInMethod,
        Err(error) => {
            tracing::warn!(%error, "cannot unlink an account");
            AccountResult::Failed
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
    let return_to =
        next().filter(|path| AccountAttempt::from_cookie(path).is_some() || is_local_path(path))?;
    Some((pending, return_to))
}

#[cfg(test)]
mod tests;
