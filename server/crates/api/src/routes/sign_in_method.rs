//! `GET /api/v1/me/sign-in-methods`: the password and the authenticator
//! apps the user has at the identity provider (ADR 0002). Passkeys have an
//! endpoint of their own. Changing them goes through the provider itself
//! (`web_session`, or the app's browser).

use std::collections::BTreeMap;

use application::ports::Credential;
use application::use_cases::ListCredentials;
use axum::Json;
use axum::extract::State;
use chrono::{DateTime, Utc};
use serde::Serialize;
use utoipa::ToSchema;
use uuid::Uuid;

use super::passkey::{deletion_parameters, problem};
use crate::extractors::CurrentUser;
use crate::problem_details::{Problem, ProblemBody};
use crate::state::AppState;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct SignInMethodsResponse {
    /// Whether the account has a password. One that came from another
    /// provider, such as Google, has none until the user sets one.
    pub has_password: bool,
    /// Authenticator apps whose one-time codes the provider asks for after
    /// the password, oldest first.
    pub totp_apps: Vec<TotpAppResponse>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct TotpAppResponse {
    pub id: Uuid,
    /// The name the user gave it; `null` if none.
    #[schema(required)]
    pub name: Option<String>,
    /// `null` if the provider does not say.
    #[schema(required)]
    pub created_at: Option<DateTime<Utc>>,
    /// Parameters to add to an authorization request in which the provider
    /// asks the user whether to remove this app. The web app opens
    /// `/api/v1/auth/delete-totp?id=<id>` instead.
    pub deletion_parameters: BTreeMap<String, String>,
}

/// The signed-in user's password and authenticator apps at the identity
/// provider.
#[utoipa::path(
    get,
    path = "/me/sign-in-methods",
    tag = "users",
    operation_id = "getSignInMethods",
    responses(
        (status = OK, description = "The user's password and authenticator apps", body = SignInMethodsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "This server cannot look into accounts at the identity provider", body = ProblemBody, content_type = "application/problem+json"),
        (status = SERVICE_UNAVAILABLE, description = "The identity provider does not answer", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_sign_in_methods(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
) -> Result<Json<SignInMethodsResponse>, Problem> {
    let directory = &state.list_credentials;
    let credentials = directory.execute(user.id).await.map_err(problem)?;
    Ok(Json(SignInMethodsResponse {
        has_password: credentials.has_password,
        totp_apps: credentials
            .totp_apps
            .into_iter()
            .filter_map(|app| TotpAppResponse::new(app, directory))
            .collect(),
    }))
}

impl TotpAppResponse {
    fn new(app: Credential, directory: &ListCredentials) -> Option<Self> {
        Some(Self {
            deletion_parameters: deletion_parameters(&app, directory)?,
            id: app.id,
            name: app.name,
            created_at: app.created_at,
        })
    }
}
