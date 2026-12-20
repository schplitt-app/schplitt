//! `GET /api/v1/me/passkeys`: the passkeys the user has at the identity
//! provider (ADR 0002). Adding and deleting them goes through the provider
//! itself (`web_session`, or the app's browser).

use std::collections::BTreeMap;

use application::ports::{AuthorizationParameters, Credential};
use application::use_cases::{ListCredentials, ListCredentialsError};
use axum::Json;
use axum::extract::State;
use chrono::{DateTime, Utc};
use serde::Serialize;
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::CurrentUser;
use crate::problem_details::{Problem, ProblemBody};
use crate::state::AppState;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PasskeyResponse {
    pub id: Uuid,
    /// The name the user gave it; `null` if none.
    #[schema(required)]
    pub name: Option<String>,
    /// `null` if the provider does not say.
    #[schema(required)]
    pub created_at: Option<DateTime<Utc>>,
    /// Parameters to add to an authorization request in which the provider
    /// asks the user whether to delete this passkey. The web app opens
    /// `/api/v1/auth/delete-passkey?id=<id>` instead.
    pub deletion_parameters: BTreeMap<String, String>,
}

/// The signed-in user's passkeys at the identity provider, oldest first.
#[utoipa::path(
    get,
    path = "/me/passkeys",
    tag = "users",
    operation_id = "listPasskeys",
    responses(
        (status = OK, description = "The user's passkeys", body = Vec<PasskeyResponse>),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "This server cannot look into accounts at the identity provider", body = ProblemBody, content_type = "application/problem+json"),
        (status = SERVICE_UNAVAILABLE, description = "The identity provider does not answer", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_passkeys(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
) -> Result<Json<Vec<PasskeyResponse>>, Problem> {
    let directory = &state.list_credentials;
    let credentials = directory.execute(user.id).await.map_err(problem)?;
    Ok(Json(
        credentials
            .passkeys
            .into_iter()
            .filter_map(|passkey| PasskeyResponse::new(passkey, directory))
            .collect(),
    ))
}

/// Why the user's credentials cannot be told.
pub(super) fn problem(error: ListCredentialsError) -> Problem {
    match error {
        ListCredentialsError::Unknown => Problem::not_found(),
        ListCredentialsError::Provider(error) => {
            tracing::warn!(%error, "cannot read credentials at the identity provider");
            Problem::unavailable()
        }
        ListCredentialsError::Storage(error) => {
            tracing::error!(error = ?error, "cannot tell whose credentials to read");
            Problem::internal()
        }
    }
}

/// What deletes the credential, for clients; `None` without access to the
/// provider's accounts, where there is no credential to delete either.
pub(super) fn deletion_parameters(
    credential: &Credential,
    directory: &ListCredentials,
) -> Option<BTreeMap<String, String>> {
    directory
        .deletion(credential.id)
        .as_ref()
        .map(AuthorizationParameters::pairs)
        .map(|pairs| pairs.iter().cloned().collect())
}

impl PasskeyResponse {
    fn new(passkey: Credential, directory: &ListCredentials) -> Option<Self> {
        Some(Self {
            deletion_parameters: deletion_parameters(&passkey, directory)?,
            id: passkey.id,
            name: passkey.name,
            created_at: passkey.created_at,
        })
    }
}
