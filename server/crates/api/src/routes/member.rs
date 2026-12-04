//! `/api/v1/groups/{groupId}/members`: placeholders, roles, removing
//! members and leaving a group.

use application::use_cases::MemberUpdate;
use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use domain::{GroupId, Member, MemberId, Role};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::{VersionQuery, name, problem};
use crate::state::AppState;

/// `owner`s change the group's settings and roles and may do everything.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, ToSchema)]
#[serde(rename_all = "lowercase")]
pub enum MemberRole {
    Owner,
    Member,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct MemberResponse {
    pub id: Uuid,
    /// A placeholder's own name, or the name from the user's account.
    pub display_name: String,
    pub role: MemberRole,
    /// A name only, for someone without an account.
    pub placeholder: bool,
    /// Left or was removed, but still pays or shares in an expense or
    /// payment. Removed members have no access, and new expenses cannot
    /// name them; an expense that has one may keep them.
    pub removed: bool,
    /// Send it back when changing or removing the member.
    pub version: i64,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct AddPlaceholderRequest {
    /// 1 to 100 characters.
    #[schema(example = "Carol")]
    pub display_name: String,
}

/// Fields left out stay as they are.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateMemberRequest {
    /// The version the change is based on.
    pub version: i64,
    /// Only for placeholders.
    #[serde(default)]
    pub display_name: Option<String>,
    /// Only owners change roles, and only for members with an account.
    #[serde(default)]
    pub role: Option<MemberRole>,
}

/// Adds a placeholder for someone without an account.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/members",
    tag = "members",
    operation_id = "addPlaceholder",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = AddPlaceholderRequest,
    responses(
        (status = CREATED, description = "The new placeholder", body = MemberResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets only owners manage members", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`group_full`: the group has as many members as it may have; `id_taken`: a member with the chosen ID exists or existed", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "Invalid name", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn add_placeholder(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<AddPlaceholderRequest>,
) -> Result<(StatusCode, Json<MemberResponse>), Problem> {
    let name = name(&request.display_name)?;
    let member = state
        .groups
        .add_placeholder
        .execute(user.id, GroupId::from_uuid(group_id), None, &name)
        .await
        .map_err(problem)?;
    Ok((StatusCode::CREATED, Json(member.into())))
}

/// Renames a placeholder or changes a member's role.
#[utoipa::path(
    patch,
    path = "/groups/{groupId}/members/{memberId}",
    tag = "members",
    operation_id = "updateMember",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("memberId" = Uuid, Path, description = "The member's ID"),
    ),
    request_body = UpdateMemberRequest,
    responses(
        (status = OK, description = "The changed member", body = MemberResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "Only owners change roles; the group may let only owners rename placeholders", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or member, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the member; `last_owner`: the group would have no owner", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_name`, `not_a_placeholder` or `placeholder_cannot_own`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_member(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, member_id)): PathParams<(Uuid, Uuid)>,
    JsonBody(request): JsonBody<UpdateMemberRequest>,
) -> Result<Json<MemberResponse>, Problem> {
    let update = MemberUpdate {
        version: request.version,
        display_name: request.display_name.as_deref().map(name).transpose()?,
        role: request.role.map(Into::into),
    };
    let member = state
        .groups
        .update_member
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            MemberId::from_uuid(member_id),
            update,
        )
        .await
        .map_err(problem)?;
    Ok(Json(member.into()))
}

/// Removes a member, or leaves the group.
#[utoipa::path(
    delete,
    path = "/groups/{groupId}/members/{memberId}",
    tag = "members",
    operation_id = "removeMember",
    description = "Removes a member; with the user's own member ID, the user leaves the group. \
        The member's expenses and payments stay.",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("memberId" = Uuid, Path, description = "The member's ID"),
        VersionQuery,
    ),
    responses(
        (status = NO_CONTENT, description = "The member is removed"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "Only owners remove owners; the group may let only owners remove members", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or member, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the member; `last_owner`: the group would have no owner", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn remove_member(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, member_id)): PathParams<(Uuid, Uuid)>,
    QueryParams(query): QueryParams<VersionQuery>,
) -> Result<StatusCode, Problem> {
    state
        .groups
        .remove_member
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            MemberId::from_uuid(member_id),
            query.version,
        )
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

impl From<Member> for MemberResponse {
    fn from(member: Member) -> Self {
        Self {
            id: member.id.as_uuid(),
            placeholder: member.is_placeholder(),
            removed: false,
            display_name: member.display_name,
            role: member.role.into(),
            version: member.version,
        }
    }
}

impl From<Role> for MemberRole {
    fn from(role: Role) -> Self {
        match role {
            Role::Owner => Self::Owner,
            Role::Member => Self::Member,
        }
    }
}

impl From<MemberRole> for Role {
    fn from(role: MemberRole) -> Self {
        match role {
            MemberRole::Owner => Self::Owner,
            MemberRole::Member => Self::Member,
        }
    }
}
