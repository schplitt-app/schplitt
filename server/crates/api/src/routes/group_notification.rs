//! `/api/v1/groups/{groupId}/notifications`: whether the user muted the
//! group, on all of their devices (ADR 0008).

use axum::Json;
use axum::extract::State;
use domain::GroupId;
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::problem;
use crate::state::AppState;

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateGroupNotificationsRequest {
    pub muted: bool,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct GroupNotificationsResponse {
    /// No device of the user is notified about the group.
    pub muted: bool,
}

/// Whether the user muted the group.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/notifications",
    tag = "devices",
    operation_id = "getGroupNotifications",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    responses(
        (status = OK, description = "Whether the group is muted", body = GroupNotificationsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_group_notifications(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
) -> Result<Json<GroupNotificationsResponse>, Problem> {
    let muted = state
        .group_notifications
        .get
        .execute(user.id, GroupId::from_uuid(group_id))
        .await
        .map_err(problem)?;
    Ok(Json(GroupNotificationsResponse { muted }))
}

/// Mute or unmute the group on all of the user's devices.
#[utoipa::path(
    put,
    path = "/groups/{groupId}/notifications",
    tag = "devices",
    operation_id = "updateGroupNotifications",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = UpdateGroupNotificationsRequest,
    responses(
        (status = OK, description = "The group is muted or unmuted", body = GroupNotificationsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_group_notifications(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<UpdateGroupNotificationsRequest>,
) -> Result<Json<GroupNotificationsResponse>, Problem> {
    state
        .group_notifications
        .update
        .execute(user.id, GroupId::from_uuid(group_id), request.muted)
        .await
        .map_err(problem)?;
    Ok(Json(GroupNotificationsResponse {
        muted: request.muted,
    }))
}
