//! Invites (ADR 0004): `/api/v1/groups/{groupId}/invites` for members, and
//! `/api/v1/invites/…` for whoever holds a link. Links have the form
//! `<server>/invite#<token>`: the part after `#` never reaches a server or
//! its logs, and the token travels in request bodies, never in URLs.

use application::use_cases::{GroupError, GroupInvite, InviteError, InvitePreview};
use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use chrono::{DateTime, Utc};
use domain::{GroupId, InviteId, InviteLifetime, MaxUses, MemberId, NewInvite};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, InviteRateLimit, JsonBody, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group;
use crate::state::AppState;

/// Longest token accepted; real ones have 43 characters.
const MAX_TOKEN_LEN: usize = 128;

/// Fields left out get their defaults.
#[derive(Debug, Default, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreateInviteRequest {
    /// 1 to 720 hours (30 days); 168 (one week) if left out.
    #[serde(default)]
    #[schema(minimum = 1, maximum = 720, example = 168)]
    pub expires_in_hours: Option<u32>,
    /// 1 to 1000; any number if left out. Personal invites can be used once.
    #[serde(default)]
    #[schema(minimum = 1, maximum = 1000)]
    pub max_uses: Option<u32>,
    /// Makes a personal invite: whoever accepts it becomes this
    /// placeholder, with its expenses and balance.
    #[serde(default)]
    pub placeholder_id: Option<Uuid>,
}

/// An invite that still lets people join. Its token is only shown once,
/// when it is created.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct InviteResponse {
    pub id: Uuid,
    /// The member who created it.
    pub created_by: Uuid,
    /// Set for a personal invite for this placeholder.
    #[schema(required)]
    pub placeholder_id: Option<Uuid>,
    /// `null`: any number of uses until it expires.
    #[schema(required)]
    pub max_uses: Option<u32>,
    pub uses: u32,
    pub created_at: DateTime<Utc>,
    pub expires_at: DateTime<Utc>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct CreatedInviteResponse {
    /// The secret for the link `<server>/invite#<token>`. It cannot be read
    /// again; keep it out of logs and URLs sent to servers.
    pub token: String,
    pub invite: InviteResponse,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct InviteTokenRequest {
    /// The part of the link after `#`.
    pub token: String,
}

/// What an invite leads to; no member list and no amounts.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct InvitePreviewResponse {
    pub group_name: String,
    /// Including placeholders.
    pub member_count: usize,
    /// The name of the member who created the invite.
    pub invited_by: String,
    /// For a personal invite, the placeholder the user will become.
    #[schema(required)]
    pub placeholder_name: Option<String>,
    pub expires_at: DateTime<Utc>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AcceptInviteResponse {
    pub group_id: Uuid,
    /// The user's member in the group.
    pub member_id: Uuid,
    /// `false` if the user was a member already; then nothing changed.
    pub joined: bool,
}

/// Creates an invite link.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/invites",
    tag = "invites",
    operation_id = "createInvite",
    description = "Creates an invite. Share it as `<server>/invite#<token>`. \
        The invite stops working when it expires or is used up. It is revoked by hand, or \
        for good when its creator leaves the group or loses the right to create it.",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = CreateInviteRequest,
    responses(
        (status = CREATED, description = "The new invite with its token", body = CreatedInviteResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets only owners invite; personal invites also need the right to manage members", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`too_many_invites`: the group has 50 open invites", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_lifetime`, `invalid_max_uses` or `not_a_placeholder`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn create_invite(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<CreateInviteRequest>,
) -> Result<(StatusCode, Json<CreatedInviteResponse>), Problem> {
    let invite = new_invite(&request)?;
    let (invite, token) = state
        .invites
        .create
        .execute(user.id, GroupId::from_uuid(group_id), &invite)
        .await
        .map_err(group_problem)?;
    let response = CreatedInviteResponse {
        token: token.as_str().to_owned(),
        invite: invite.into(),
    };
    Ok((StatusCode::CREATED, Json(response)))
}

/// The group's invites that still let people join.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/invites",
    tag = "invites",
    operation_id = "listInvites",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    responses(
        (status = OK, description = "Invites, oldest first", body = Vec<InviteResponse>),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets only owners invite", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_invites(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
) -> Result<Json<Vec<InviteResponse>>, Problem> {
    let invites = state
        .invites
        .list
        .execute(user.id, GroupId::from_uuid(group_id))
        .await
        .map_err(group_problem)?;
    Ok(Json(invites.into_iter().map(Into::into).collect()))
}

/// Revokes an invite, so its link no longer works.
#[utoipa::path(
    delete,
    path = "/groups/{groupId}/invites/{inviteId}",
    tag = "invites",
    operation_id = "revokeInvite",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("inviteId" = Uuid, Path, description = "The invite's ID"),
    ),
    responses(
        (status = NO_CONTENT, description = "The invite is revoked"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "Members only revoke invites they created", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or invite, the invite was revoked already, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn revoke_invite(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, invite_id)): PathParams<(Uuid, Uuid)>,
) -> Result<StatusCode, Problem> {
    state
        .invites
        .revoke
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            InviteId::from_uuid(invite_id),
        )
        .await
        .map_err(group_problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Shows what an invite leads to, also without signing in.
#[utoipa::path(
    post,
    path = "/invites/preview",
    tag = "invites",
    operation_id = "previewInvite",
    description = "Anyone holding the link may call this, signed in or not. A POST, so that \
        the token stays out of URLs. Limited per client address.",
    security(()),
    request_body = InviteTokenRequest,
    responses(
        (status = OK, description = "The group the invite leads to", body = InvitePreviewResponse),
        (status = NOT_FOUND, description = "`invalid_invite`: unknown, expired, used up or revoked", body = ProblemBody, content_type = "application/problem+json"),
        (status = TOO_MANY_REQUESTS, description = "`rate_limited`: wait as `Retry-After` says", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn preview_invite(
    _: InviteRateLimit,
    State(state): State<AppState>,
    JsonBody(request): JsonBody<InviteTokenRequest>,
) -> Result<Json<InvitePreviewResponse>, Problem> {
    let token = token(&request)?;
    let preview = state
        .invites
        .preview
        .execute(token)
        .await
        .map_err(invite_problem)?;
    Ok(Json(preview.into()))
}

/// Joins the group an invite leads to.
#[utoipa::path(
    post,
    path = "/invites/accept",
    tag = "invites",
    operation_id = "acceptInvite",
    description = "Adds the signed-in user to the group; a personal invite makes them its \
        placeholder. A user who left the group gets their old member back. Accepting again \
        changes nothing. Limited per client address.",
    request_body = InviteTokenRequest,
    responses(
        (status = OK, description = "The user's member in the group", body = AcceptInviteResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "`invalid_invite`: unknown, expired, used up or revoked", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`already_member`: a personal invite, but the user is or was a member of the group; `group_full`: the group has as many members as the server allows; `too_many_groups`: the user is in as many groups as the server allows", body = ProblemBody, content_type = "application/problem+json"),
        (status = TOO_MANY_REQUESTS, description = "`rate_limited`: wait as `Retry-After` says", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn accept_invite(
    _: InviteRateLimit,
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    JsonBody(request): JsonBody<InviteTokenRequest>,
) -> Result<Json<AcceptInviteResponse>, Problem> {
    let token = token(&request)?;
    let membership = state
        .invites
        .accept
        .execute(&user, token)
        .await
        .map_err(invite_problem)?;
    Ok(Json(AcceptInviteResponse {
        group_id: membership.group.as_uuid(),
        member_id: membership.member.as_uuid(),
        joined: membership.joined,
    }))
}

fn new_invite(request: &CreateInviteRequest) -> Result<NewInvite, Problem> {
    let lifetime = request
        .expires_in_hours
        .map_or(Ok(InviteLifetime::default()), InviteLifetime::from_hours)
        .map_err(|_| {
            Problem::invalid("invalid_lifetime", "Invites last 1 to 720 hours (30 days).")
        })?;
    let max_uses = request
        .max_uses
        .map(MaxUses::new)
        .transpose()
        .map_err(|_| {
            Problem::invalid("invalid_max_uses", "Invites can be used 1 to 1000 times.")
        })?;
    match request.placeholder_id {
        None => Ok(NewInvite::for_anyone(lifetime, max_uses)),
        Some(_) if max_uses.is_some_and(|max| max != MaxUses::ONCE) => Err(Problem::invalid(
            "invalid_max_uses",
            "Personal invites can be used once.",
        )),
        Some(placeholder) => Ok(NewInvite::for_placeholder(
            lifetime,
            MemberId::from_uuid(placeholder),
        )),
    }
}

fn token(request: &InviteTokenRequest) -> Result<&str, Problem> {
    if request.token.is_empty() || request.token.len() > MAX_TOKEN_LEN {
        return Err(invalid_invite());
    }
    Ok(&request.token)
}

fn invalid_invite() -> Problem {
    Problem::not_found_because(
        "invalid_invite",
        "The invite is unknown, expired, used up or revoked. Ask for a new link.",
    )
}

fn group_problem(error: GroupError) -> Problem {
    match error {
        GroupError::NotAPlaceholder => Problem::invalid(
            "not_a_placeholder",
            "Personal invites are for placeholders of the group.",
        ),
        other => group::problem(other),
    }
}

fn invite_problem(error: InviteError) -> Problem {
    match error {
        InviteError::Invalid => invalid_invite(),
        InviteError::GroupFull => Problem::conflict(
            "group_full",
            "The group has as many members as it may have; ask its admins to make room.",
        ),
        InviteError::TooManyGroups => super::group::too_many_groups(),
        InviteError::AlreadyMember => Problem::conflict(
            "already_member",
            "You are or were a member of this group, so you cannot take over a placeholder.",
        ),
        InviteError::Storage(error) => {
            tracing::error!(error = ?error, "cannot access the invites");
            Problem::internal()
        }
    }
}

impl From<GroupInvite> for InviteResponse {
    fn from(listed: GroupInvite) -> Self {
        let invite = listed.invite;
        Self {
            id: invite.id.as_uuid(),
            created_by: listed.created_by.as_uuid(),
            placeholder_id: invite.placeholder.map(MemberId::as_uuid),
            max_uses: invite.max_uses.map(MaxUses::get),
            uses: invite.uses,
            created_at: invite.created_at,
            expires_at: invite.expires_at,
        }
    }
}

impl From<InvitePreview> for InvitePreviewResponse {
    fn from(preview: InvitePreview) -> Self {
        Self {
            group_name: preview.group_name.as_str().to_owned(),
            member_count: preview.member_count,
            invited_by: preview.invited_by,
            placeholder_name: preview.placeholder_name,
            expires_at: preview.expires_at,
        }
    }
}
