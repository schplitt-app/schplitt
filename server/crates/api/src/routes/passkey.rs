//! `GET /api/v1/me/passkeys`: the passkeys the user has at the identity
//! provider (ADR 0002). Adding and deleting them goes through the provider
//! itself (`web_session`, or the app's browser).

use std::collections::BTreeMap;

use application::ports::{AuthorizationParameters, Passkey};
use application::use_cases::ListPasskeysError;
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
    let passkeys = state
        .list_passkeys
        .execute(user.id)
        .await
        .map_err(|error| match error {
            ListPasskeysError::Unknown => Problem::not_found(),
            ListPasskeysError::Provider(error) => {
                tracing::warn!(%error, "cannot list passkeys at the identity provider");
                Problem::unavailable()
            }
            ListPasskeysError::Storage(error) => {
                tracing::error!(error = ?error, "cannot tell whose passkeys to list");
                Problem::internal()
            }
        })?;
    Ok(Json(passkeys.into_iter().map(Into::into).collect()))
}

impl From<(Passkey, AuthorizationParameters)> for PasskeyResponse {
    fn from((passkey, deletion): (Passkey, AuthorizationParameters)) -> Self {
        Self {
            id: passkey.id,
            name: passkey.name,
            created_at: passkey.created_at,
            deletion_parameters: deletion.pairs().iter().cloned().collect(),
        }
    }
}
