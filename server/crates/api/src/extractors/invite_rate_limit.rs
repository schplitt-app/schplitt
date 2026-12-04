//! `InviteRateLimit`: counts a request against the client's limit for the
//! invite endpoints and refuses it with 429 once the limit is reached.
//! Handlers take it first, so refused requests cost nothing else.

use axum::extract::FromRequestParts;
use axum::http::request::Parts;

use crate::problem_details::Problem;
use crate::state::AppState;

pub struct InviteRateLimit;

impl FromRequestParts<AppState> for InviteRateLimit {
    type Rejection = Problem;

    fn from_request_parts(
        parts: &mut Parts,
        state: &AppState,
    ) -> impl Future<Output = Result<Self, Problem>> + Send {
        let checked = state
            .invite_rate_limiter
            .check(parts)
            .map(|()| Self)
            .map_err(Problem::too_many_requests);
        std::future::ready(checked)
    }
}
