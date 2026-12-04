//! Protection against cross-site request forgery for every route (ADR
//! 0011). Browsers send the session cookie along with requests that other
//! sites trigger, including sibling subdomains, which `SameSite` counts as
//! the same site. So a request with the cookie that may change something
//! must come from the web app's own origin.

use axum::extract::{Request, State};
use axum::http::Method;
use axum::middleware::Next;
use axum::response::{IntoResponse, Response};

use crate::problem_details::Problem;
use crate::state::AppState;

/// Middleware: refuses requests that carry the session cookie, use a method
/// other than GET, HEAD or OPTIONS and do not come from `PUBLIC_URL`.
/// Requests without the cookie, such as the apps' bearer requests, pass.
pub async fn require_same_origin(
    State(state): State<AppState>,
    request: Request,
    next: Next,
) -> Response {
    let reads_only = matches!(
        *request.method(),
        Method::GET | Method::HEAD | Method::OPTIONS
    );
    let has_session = state.web.session_cookie().read(request.headers()).is_some();
    if !reads_only && has_session && !state.web.is_same_origin(request.headers()) {
        return Problem::cross_origin().into_response();
    }
    next.run(request).await
}
