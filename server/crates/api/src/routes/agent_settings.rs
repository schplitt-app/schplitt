//! `/api/v1/me/ai`: what the signed-in user lets their AI agents do
//! (ADR 0012): their own limit, the AI apps that signed in for them, which
//! reach nothing until they approve them, and keys for clients that cannot
//! sign in with OAuth.
//!
//! Only the web app's session and the mobile app's tokens reach these
//! routes, never an agent's: an agent cannot let itself in.

use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use chrono::{DateTime, Utc};
use domain::{
    AgentAccess, AgentApp, AgentAppId, AgentAppStatus, AgentKey, AgentKeyId, AgentKeyName,
};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use application::use_cases::{AgentError, MAX_KEY_DAYS};

use crate::extractors::{CurrentUser, JsonBody, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::state::AppState;

/// How far AI agents may go, from nothing to changing others' entries.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub enum AgentAccessDto {
    /// They see nothing.
    None,
    /// They read groups, entries and balances.
    Read,
    /// They also record expenses and payments.
    Add,
    /// They also change the entries the user recorded or paid.
    EditOwn,
    /// They also change those of others, where the group lets the user.
    EditAll,
}

impl From<AgentAccess> for AgentAccessDto {
    fn from(access: AgentAccess) -> Self {
        match access {
            AgentAccess::None => Self::None,
            AgentAccess::Read => Self::Read,
            AgentAccess::Add => Self::Add,
            AgentAccess::EditOwn => Self::EditOwn,
            AgentAccess::EditAll => Self::EditAll,
        }
    }
}

impl From<AgentAccessDto> for AgentAccess {
    fn from(access: AgentAccessDto) -> Self {
        match access {
            AgentAccessDto::None => Self::None,
            AgentAccessDto::Read => Self::Read,
            AgentAccessDto::Add => Self::Add,
            AgentAccessDto::EditOwn => Self::EditOwn,
            AgentAccessDto::EditAll => Self::EditAll,
        }
    }
}

/// Whether the user let an AI app in.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub enum AgentAppStatusDto {
    /// It signed in and waits for the user; it reaches nothing yet.
    Pending,
    Approved,
    /// The user refused it.
    Rejected,
}

impl From<AgentAppStatus> for AgentAppStatusDto {
    fn from(status: AgentAppStatus) -> Self {
        match status {
            AgentAppStatus::Pending => Self::Pending,
            AgentAppStatus::Approved => Self::Approved,
            AgentAppStatus::Rejected => Self::Rejected,
        }
    }
}

/// An AI app that signed in for the user.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AgentAppResponse {
    pub id: Uuid,
    /// What the app calls itself; any app can choose any name.
    #[schema(example = "Claude")]
    pub name: String,
    /// Where its tokens go, such as `claude.ai`: what to check before
    /// approving. `null` if the provider does not tell.
    #[schema(example = "claude.ai")]
    pub origin: Option<String>,
    pub status: AgentAppStatusDto,
    pub created_at: DateTime<Utc>,
    pub last_used_at: Option<DateTime<Utc>>,
}

impl From<AgentApp> for AgentAppResponse {
    fn from(app: AgentApp) -> Self {
        Self {
            id: app.id.as_uuid(),
            name: app.name,
            origin: app.origin,
            status: app.status.into(),
            created_at: app.created_at,
            last_used_at: app.last_used_at,
        }
    }
}

/// A key for a client without OAuth; the key itself is shown only once.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AgentKeyResponse {
    pub id: Uuid,
    #[schema(example = "Ollama on the laptop")]
    pub name: String,
    pub created_at: DateTime<Utc>,
    pub expires_at: DateTime<Utc>,
    pub last_used_at: Option<DateTime<Utc>>,
}

impl From<AgentKey> for AgentKeyResponse {
    fn from(key: AgentKey) -> Self {
        Self {
            id: key.id.as_uuid(),
            name: key.name.as_str().to_owned(),
            created_at: key.created_at,
            expires_at: key.expires_at,
            last_used_at: key.last_used_at,
        }
    }
}

/// What the user lets their AI agents do.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AgentSettingsResponse {
    /// The user's own limit for all their agents; groups may set a lower
    /// one.
    pub access: AgentAccessDto,
    /// Newest first; pending ones wait for the user.
    pub apps: Vec<AgentAppResponse>,
    /// The keys that still work, newest first.
    pub keys: Vec<AgentKeyResponse>,
    /// Most approved apps and working keys the user may have together
    /// (`MAX_AI_CLIENTS_PER_USER`, default 3); pending and refused apps do
    /// not count. Beyond it, approving and creating get 409
    /// `too_many_ai_clients`.
    #[schema(example = 3)]
    pub max_clients: u32,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateAgentSettingsRequest {
    pub access: AgentAccessDto,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreateAgentKeyRequest {
    /// 1 to 100 characters, to tell the keys apart.
    #[schema(example = "Ollama on the laptop")]
    pub name: String,
    /// 1 to 365; 90 if left out.
    #[serde(default)]
    #[schema(example = 90)]
    pub days: Option<u16>,
}

/// The new key, with the key itself, which is shown only this once.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct CreatedAgentKeyResponse {
    pub key: AgentKeyResponse,
    /// Send it as `Authorization: Bearer <token>` to the MCP endpoint.
    #[schema(example = "schplitt_agent_…")]
    pub token: String,
}

/// Days a key lives unless the user says otherwise.
const DEFAULT_KEY_DAYS: u16 = 90;

fn problem(error: AgentError) -> Problem {
    match error {
        AgentError::NotFound => Problem::not_found(),
        AgentError::TooManyClients => Problem::conflict(
            "too_many_ai_clients",
            "The user has as many approved AI apps and agent keys as the server allows; \
             remove one first.",
        ),
        AgentError::InvalidLifetime => {
            Problem::invalid("invalid_key_lifetime", "A key lives 1 to 365 days.")
        }
        AgentError::Storage(error) => storage(&error),
    }
}

fn storage(error: &dyn std::error::Error) -> Problem {
    tracing::error!(%error, "cannot read or write the AI agent settings");
    Problem::internal()
}

async fn settings(state: &AppState, user: &domain::User) -> Result<AgentSettingsResponse, Problem> {
    let access = state
        .agents
        .get_access
        .execute(user.id)
        .await
        .map_err(|error| storage(&error))?;
    let apps = state
        .agents
        .list_apps
        .execute(user.id)
        .await
        .map_err(|error| storage(&error))?;
    let keys = state
        .agents
        .list_keys
        .execute(user.id)
        .await
        .map_err(|error| storage(&error))?;
    Ok(AgentSettingsResponse {
        access: access.into(),
        apps: apps.into_iter().map(Into::into).collect(),
        keys: keys.into_iter().map(Into::into).collect(),
        max_clients: u32::try_from(state.agents.max_clients).unwrap_or(u32::MAX),
    })
}

/// What the user lets their AI agents do.
#[utoipa::path(
    get,
    path = "/me/ai",
    tag = "ai",
    operation_id = "getAgentSettings",
    responses(
        (status = OK, description = "The limit, apps and keys", body = AgentSettingsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_agent_settings(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
) -> Result<Json<AgentSettingsResponse>, Problem> {
    Ok(Json(settings(&state, &user).await?))
}

/// Changes the user's own limit for their AI agents.
#[utoipa::path(
    patch,
    path = "/me/ai",
    tag = "ai",
    operation_id = "updateAgentSettings",
    request_body = UpdateAgentSettingsRequest,
    responses(
        (status = OK, description = "The settings as they are now", body = AgentSettingsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_agent_settings(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    JsonBody(request): JsonBody<UpdateAgentSettingsRequest>,
) -> Result<Json<AgentSettingsResponse>, Problem> {
    state
        .agents
        .set_access
        .execute(user.id, request.access.into())
        .await
        .map_err(|error| storage(&error))?;
    Ok(Json(settings(&state, &user).await?))
}

async fn decide(
    state: &AppState,
    user: &domain::User,
    app_id: Uuid,
    approve: bool,
) -> Result<Json<AgentAppResponse>, Problem> {
    let app = state
        .agents
        .decide_app
        .execute(user.id, AgentAppId::from_uuid(app_id), approve)
        .await
        .map_err(problem)?;
    Ok(Json(app.into()))
}

/// Lets an AI app in: from now on it acts for the user, within the limits.
#[utoipa::path(
    post,
    path = "/me/ai/apps/{appId}/approve",
    tag = "ai",
    operation_id = "approveAgentApp",
    params(("appId" = Uuid, Path, description = "The app's ID")),
    responses(
        (status = OK, description = "The approved app", body = AgentAppResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such app of the user's", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`too_many_ai_clients`: the user has as many approved apps and keys as the server allows (`maxClients`)", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn approve_agent_app(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(app_id): PathParams<Uuid>,
) -> Result<Json<AgentAppResponse>, Problem> {
    decide(&state, &user, app_id, true).await
}

/// Refuses an AI app; it stays refused until the user removes it.
#[utoipa::path(
    post,
    path = "/me/ai/apps/{appId}/reject",
    tag = "ai",
    operation_id = "rejectAgentApp",
    params(("appId" = Uuid, Path, description = "The app's ID")),
    responses(
        (status = OK, description = "The refused app", body = AgentAppResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such app of the user's", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn reject_agent_app(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(app_id): PathParams<Uuid>,
) -> Result<Json<AgentAppResponse>, Problem> {
    decide(&state, &user, app_id, false).await
}

/// Disconnects an AI app; if it signs in again, the user is asked again.
#[utoipa::path(
    delete,
    path = "/me/ai/apps/{appId}",
    tag = "ai",
    operation_id = "removeAgentApp",
    params(("appId" = Uuid, Path, description = "The app's ID")),
    responses(
        (status = NO_CONTENT, description = "The app is gone"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such app of the user's", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn remove_agent_app(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(app_id): PathParams<Uuid>,
) -> Result<StatusCode, Problem> {
    state
        .agents
        .remove_app
        .execute(user.id, AgentAppId::from_uuid(app_id))
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Makes a key for an AI client without OAuth, such as a model on the
/// user's own computer; the key is shown only in this answer.
#[utoipa::path(
    post,
    path = "/me/ai/keys",
    tag = "ai",
    operation_id = "createAgentKey",
    request_body = CreateAgentKeyRequest,
    responses(
        (status = CREATED, description = "The key, shown once", body = CreatedAgentKeyResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`too_many_ai_clients`: the user has as many approved apps and keys as the server allows (`maxClients`)", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_key_name` or `invalid_key_lifetime`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn create_agent_key(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    JsonBody(request): JsonBody<CreateAgentKeyRequest>,
) -> Result<(StatusCode, Json<CreatedAgentKeyResponse>), Problem> {
    let name = AgentKeyName::parse(&request.name).map_err(|_| {
        Problem::invalid(
            "invalid_key_name",
            "Names have 1 to 100 characters, without characters that are not shown.",
        )
    })?;
    let days = request.days.unwrap_or(DEFAULT_KEY_DAYS);
    let (key, token) = state
        .agents
        .create_key
        .execute(user.id, &name, days)
        .await
        .map_err(problem)?;
    Ok((
        StatusCode::CREATED,
        Json(CreatedAgentKeyResponse {
            key: key.into(),
            token,
        }),
    ))
}

/// Revokes a key at once.
#[utoipa::path(
    delete,
    path = "/me/ai/keys/{keyId}",
    tag = "ai",
    operation_id = "revokeAgentKey",
    params(("keyId" = Uuid, Path, description = "The key's ID")),
    responses(
        (status = NO_CONTENT, description = "The key no longer works"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such key of the user's that still works", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn revoke_agent_key(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(key_id): PathParams<Uuid>,
) -> Result<StatusCode, Problem> {
    state
        .agents
        .revoke_key
        .execute(user.id, AgentKeyId::from_uuid(key_id))
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Kept in step with the use case's limits.
const _: () = assert!(MAX_KEY_DAYS == 365);
