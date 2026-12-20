//! Errors as RFC 9457 problem details (`application/problem+json`).

use std::borrow::Cow;
use std::time::Duration;

use axum::Json;
use axum::extract::rejection::{JsonRejection, PathRejection, QueryRejection};
use axum::http::{HeaderValue, StatusCode, header};
use axum::response::{IntoResponse, Response};
use serde::Serialize;
use utoipa::ToSchema;

/// The media type of problem details.
pub const PROBLEM_JSON: &str = "application/problem+json";

/// An error response. Titles and details are written for API clients, not
/// end users, and never contain internal error messages.
#[derive(Debug)]
pub struct Problem {
    status: StatusCode,
    title: &'static str,
    detail: Option<Cow<'static, str>>,
    code: Option<&'static str>,
    /// `WWW-Authenticate` value for 401 responses (RFC 6750).
    challenge: Option<&'static str>,
    /// `Retry-After` in seconds for 429 responses.
    retry_after: Option<u64>,
}

/// An error, described by RFC 9457.
#[derive(Debug, Serialize, ToSchema)]
#[schema(as = Problem)]
pub struct ProblemBody {
    /// Always `about:blank`; `code` tells errors with the same status apart.
    #[serde(rename = "type")]
    #[schema(example = "about:blank")]
    kind: &'static str,
    title: &'static str,
    status: u16,
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(nullable = false)]
    detail: Option<Cow<'static, str>>,
    /// A stable, machine-readable reason, e.g. `version_conflict`.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(nullable = false)]
    code: Option<&'static str>,
}

impl Problem {
    const fn new(status: StatusCode, title: &'static str) -> Self {
        Self {
            status,
            title,
            detail: None,
            code: None,
            challenge: None,
            retry_after: None,
        }
    }

    #[must_use]
    pub(crate) fn detail(mut self, detail: impl Into<Cow<'static, str>>) -> Self {
        self.detail = Some(detail.into());
        self
    }

    #[must_use]
    pub(crate) const fn code(mut self, code: &'static str) -> Self {
        self.code = Some(code);
        self
    }

    pub(crate) const fn status(&self) -> StatusCode {
        self.status
    }

    #[cfg(test)]
    pub(crate) const fn error_code(&self) -> Option<&'static str> {
        self.code
    }

    /// Neither a bearer token nor a live session cookie was sent.
    #[must_use]
    pub fn unauthenticated() -> Self {
        Self {
            challenge: Some(r#"Bearer realm="schplitt""#),
            ..Self::new(StatusCode::UNAUTHORIZED, "Authentication required").detail(
                "Sign in to the web app, or send an access token as `Authorization: Bearer <token>`.",
            )
        }
    }

    /// The bearer token was rejected.
    #[must_use]
    pub fn invalid_token() -> Self {
        Self {
            challenge: Some(r#"Bearer realm="schplitt", error="invalid_token""#),
            ..Self::new(StatusCode::UNAUTHORIZED, "Invalid access token")
                .detail("The access token is malformed, expired or not meant for this API.")
        }
    }

    /// A request with the session cookie that does not come from the web
    /// app's own pages (cross-site request forgery protection).
    #[must_use]
    pub fn cross_origin() -> Self {
        Self::new(StatusCode::FORBIDDEN, "Cross-origin request refused")
            .detail("Requests that use the session cookie must come from the web app.")
    }

    /// The user may not do this in the group (ADR 0004).
    #[must_use]
    pub fn forbidden(detail: &'static str) -> Self {
        Self::new(StatusCode::FORBIDDEN, "Not allowed")
            .detail(detail)
            .code("forbidden")
    }

    /// The user's account waits for an admin's approval (ADR 0004); until
    /// then, the user may only see that.
    #[must_use]
    pub fn account_pending() -> Self {
        Self::new(StatusCode::FORBIDDEN, "Account waiting for approval")
            .detail("An admin of this server has to approve the account first.")
            .code("account_pending")
    }

    /// The change needs a recent sign-in at the identity provider
    /// (ADR 0002).
    #[must_use]
    pub fn stale_sign_in() -> Self {
        Self::new(StatusCode::FORBIDDEN, "Sign in again")
            .detail("This needs an access token from a sign-in a few minutes ago at most.")
            .code("stale_sign_in")
    }

    /// The request cannot be read; `code` says why.
    #[must_use]
    pub fn bad_request(code: &'static str, detail: &'static str) -> Self {
        Self::new(StatusCode::BAD_REQUEST, "Malformed request")
            .detail(detail)
            .code(code)
    }

    /// The request body is larger than the server takes.
    #[must_use]
    pub fn too_large(code: &'static str, detail: &'static str) -> Self {
        Self::new(StatusCode::PAYLOAD_TOO_LARGE, "Request too large")
            .detail(detail)
            .code(code)
    }

    /// The request conflicts with the stored state; `code` says how.
    #[must_use]
    pub fn conflict(code: &'static str, detail: &'static str) -> Self {
        Self::new(StatusCode::CONFLICT, "Conflict")
            .detail(detail)
            .code(code)
    }

    /// The request is well-formed, but a value is not acceptable.
    #[must_use]
    pub fn invalid(code: &'static str, detail: &'static str) -> Self {
        Self::new(StatusCode::UNPROCESSABLE_ENTITY, "Invalid request")
            .detail(detail)
            .code(code)
    }

    /// The client sent too many requests; it may try again after `wait`.
    #[must_use]
    pub fn too_many_requests(wait: Duration) -> Self {
        // Whole seconds, rounded up, so a retry right then succeeds.
        let seconds = wait.as_secs() + u64::from(wait.subsec_nanos() > 0);
        Self {
            retry_after: Some(seconds.max(1)),
            ..Self::new(StatusCode::TOO_MANY_REQUESTS, "Too many requests")
                .detail("Wait as long as `Retry-After` says, then try again.")
                .code("rate_limited")
        }
    }

    /// A dependency such as the identity provider is down.
    #[must_use]
    pub fn unavailable() -> Self {
        Self::new(
            StatusCode::SERVICE_UNAVAILABLE,
            "Service temporarily unavailable",
        )
        .detail("Please try again in a moment.")
    }

    #[must_use]
    pub fn internal() -> Self {
        Self::new(StatusCode::INTERNAL_SERVER_ERROR, "Internal server error")
    }

    /// The path exists, but not for this HTTP method; Axum adds `Allow`.
    #[must_use]
    pub fn method_not_allowed() -> Self {
        Self::new(StatusCode::METHOD_NOT_ALLOWED, "Method not allowed")
    }

    #[must_use]
    pub fn not_found() -> Self {
        Self::new(StatusCode::NOT_FOUND, "Not found")
    }

    /// Replaces the detail with one written at run time, such as a
    /// description of what in a request does not fit its schema.
    #[must_use]
    pub fn with_detail(self, detail: String) -> Self {
        self.detail(detail)
    }

    /// Not found, with a `code` that says what is missing.
    #[must_use]
    pub fn not_found_because(code: &'static str, detail: &'static str) -> Self {
        Self::not_found().detail(detail).code(code)
    }
}

/// A body that is not JSON, not valid JSON, does not fit the schema or
/// is too large. The detail is Axum's description, which names the field
/// and position but nothing from the server.
impl From<JsonRejection> for Problem {
    fn from(rejection: JsonRejection) -> Self {
        let status = rejection.status();
        let title = match status {
            StatusCode::BAD_REQUEST => "Malformed request",
            StatusCode::UNPROCESSABLE_ENTITY => "Invalid request",
            StatusCode::UNSUPPORTED_MEDIA_TYPE => "Unsupported media type",
            StatusCode::PAYLOAD_TOO_LARGE => "Request too large",
            other => other.canonical_reason().unwrap_or("Request refused"),
        };
        Self::new(status, title).detail(rejection.body_text())
    }
}

/// An ID in the path that is not a UUID cannot name anything.
impl From<PathRejection> for Problem {
    fn from(rejection: PathRejection) -> Self {
        match rejection {
            PathRejection::FailedToDeserializePathParams(_) => Self::not_found(),
            other => {
                tracing::error!(error = %other.body_text(), "cannot read the path");
                Self::internal()
            }
        }
    }
}

impl From<QueryRejection> for Problem {
    fn from(rejection: QueryRejection) -> Self {
        Self::new(StatusCode::BAD_REQUEST, "Malformed request").detail(rejection.body_text())
    }
}

impl Problem {
    /// The body, for embedding the problem in another response.
    #[must_use]
    pub fn into_body(self) -> ProblemBody {
        ProblemBody {
            kind: "about:blank",
            title: self.title,
            status: self.status.as_u16(),
            detail: self.detail,
            code: self.code,
        }
    }
}

impl IntoResponse for Problem {
    fn into_response(self) -> Response {
        let (status, retry_after, challenge) = (self.status, self.retry_after, self.challenge);
        let mut response = (status, Json(self.into_body())).into_response();
        let headers = response.headers_mut();
        headers.insert(header::CONTENT_TYPE, HeaderValue::from_static(PROBLEM_JSON));
        if let Some(seconds) = retry_after {
            headers.insert(header::RETRY_AFTER, HeaderValue::from(seconds));
        }
        if let Some(challenge) = challenge {
            headers.insert(
                header::WWW_AUTHENTICATE,
                HeaderValue::from_static(challenge),
            );
        }
        response
    }
}
