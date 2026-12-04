//! `/api/v1/groups/{groupId}/reminders`: ask members to pay what the
//! settlement says they owe (ADR 0008).

use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use chrono::{DateTime, Utc};
use domain::{GroupId, MemberId, ReminderTarget};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use application::ports::SentReminder;

use crate::extractors::{CurrentUser, JsonBody, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::problem;
use crate::state::AppState;

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RemindToPayRequest {
    /// A member who pays the user in the settlement. Without it, every
    /// member who pays in the settlement is reminded, except the user.
    pub member_id: Option<Uuid>,
}

/// A reminder the user sent.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ReminderResponse {
    /// The member reminded.
    pub member_id: Uuid,
    pub sent_at: DateTime<Utc>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct RemindersResponse {
    /// Ordered by member.
    pub reminders: Vec<ReminderResponse>,
}

impl From<Vec<SentReminder>> for RemindersResponse {
    fn from(sent: Vec<SentReminder>) -> Self {
        Self {
            reminders: sent
                .into_iter()
                .map(|reminder| ReminderResponse {
                    member_id: reminder.member.as_uuid(),
                    sent_at: reminder.sent_at,
                })
                .collect(),
        }
    }
}

/// The user's reminders in the group within the last 24 hours, the latest per member.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/reminders",
    tag = "balances",
    operation_id = "listReminders",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    responses(
        (status = OK, description = "Whom the user reminded, and when", body = RemindersResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_reminders(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
) -> Result<Json<RemindersResponse>, Problem> {
    let sent = state
        .reminders
        .list
        .execute(user.id, GroupId::from_uuid(group_id))
        .await
        .map_err(problem)?;
    Ok(Json(sent.into()))
}

/// Remind one member, or everyone who pays in the settlement, to pay.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/reminders",
    tag = "balances",
    operation_id = "remindToPay",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = RemindToPayRequest,
    responses(
        (status = CREATED, description = "The reminders sent; members reminded within the last 24 hours are left out", body = RemindersResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`not_remindable`: the member is a placeholder, the user or not in the group; `nothing_owed`: nobody of them pays (the user, for a single reminder)", body = ProblemBody, content_type = "application/problem+json"),
        (status = TOO_MANY_REQUESTS, description = "`reminded_recently`: the user reminded all of them within the last 24 hours; `Retry-After` says when the first can be reminded again", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn remind_to_pay(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<RemindToPayRequest>,
) -> Result<(StatusCode, Json<RemindersResponse>), Problem> {
    let target = request.member_id.map_or(ReminderTarget::Everyone, |id| {
        ReminderTarget::One(MemberId::from_uuid(id))
    });
    let sent = state
        .reminders
        .remind
        .execute(user.id, GroupId::from_uuid(group_id), target)
        .await
        .map_err(problem)?;
    Ok((StatusCode::CREATED, Json(sent.into())))
}
