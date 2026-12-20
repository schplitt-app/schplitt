//! `GET /api/v1/legal-links`: where the operator's privacy policy and
//! legal notice are, so that the web app and the app can link to them.
//! Every server has its own operator, so the pages are theirs and live
//! outside Schplitt; the server only names them.

use axum::Json;
use axum::extract::State;
use serde::Serialize;
use url::Url;
use utoipa::ToSchema;

use crate::state::AppState;

/// The operator's pages, from `PRIVACY_POLICY_URL` and `LEGAL_NOTICE_URL`.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct LegalLinks {
    privacy_policy: Option<String>,
    legal_notice: Option<String>,
}

#[derive(Debug, thiserror::Error, PartialEq, Eq)]
#[error("{variable} must be an absolute http(s) URL, got {value:?}")]
pub struct WebPageError {
    variable: &'static str,
    value: String,
}

impl LegalLinks {
    /// The pages at `privacy_policy` and `legal_notice`; an empty or
    /// missing value names no page.
    ///
    /// # Errors
    ///
    /// [`WebPageError`] if a value is not an absolute http(s) URL: the
    /// app opens it in a browser and has no base to resolve it against.
    pub fn new(
        privacy_policy: Option<&str>,
        legal_notice: Option<&str>,
    ) -> Result<Self, WebPageError> {
        Ok(Self {
            privacy_policy: web_page("PRIVACY_POLICY_URL", privacy_policy)?,
            legal_notice: web_page("LEGAL_NOTICE_URL", legal_notice)?,
        })
    }
}

/// The page that the environment variable `variable` names with `value`,
/// for clients to open in a browser; an empty or missing value names none.
///
/// # Errors
///
/// [`WebPageError`] if the value is not an absolute http(s) URL.
pub fn web_page(
    variable: &'static str,
    value: Option<&str>,
) -> Result<Option<String>, WebPageError> {
    let Some(value) = value.map(str::trim).filter(|value| !value.is_empty()) else {
        return Ok(None);
    };
    match Url::parse(value) {
        Ok(url) if matches!(url.scheme(), "http" | "https") && url.has_host() => {
            Ok(Some(url.into()))
        }
        _ => Err(WebPageError {
            variable,
            value: value.to_owned(),
        }),
    }
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct LegalLinksResponse {
    /// The operator's privacy policy; `null` if they named none.
    #[schema(example = "https://schplitt.example.org/privacy")]
    pub privacy_policy_url: Option<String>,
    /// The operator's legal notice (in Germany, the Impressum); `null` if
    /// they named none.
    #[schema(example = "https://schplitt.example.org/legal-notice")]
    pub legal_notice_url: Option<String>,
}

/// Where this server's privacy policy and legal notice are.
#[utoipa::path(
    get,
    path = "/legal-links",
    tag = "legal",
    operation_id = "getLegalLinks",
    security(()),
    responses(
        (status = OK, description = "The operator's pages, or null for those they named none of", body = LegalLinksResponse),
    ),
)]
pub(crate) async fn get_legal_links(State(state): State<AppState>) -> Json<LegalLinksResponse> {
    Json(LegalLinksResponse {
        privacy_policy_url: state.legal_links.privacy_policy.clone(),
        legal_notice_url: state.legal_links.legal_notice.clone(),
    })
}

#[cfg(test)]
mod tests;
