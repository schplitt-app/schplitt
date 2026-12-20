//! `/api/v1/groups/{groupId}/activities`: who changed what in a group and
//! when, page by page (ADR 0006).

use application::ports::{ActivityPage, NamedMember, PageSize};
use axum::Json;
use axum::extract::State;
use chrono::{DateTime, NaiveDate, Utc};
use domain::{
    ActingAgent, Activity, ActivityEvent, ActivityField, CategorySnapshot, GroupId, Snapshot,
};
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::agent_settings::AgentAccessDto;
use crate::routes::category::CategoryResponse;
use crate::routes::expense::SplitMethod;
use crate::routes::group::problem;
use crate::routes::member::MemberRole;
use crate::state::AppState;

#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
#[serde(deny_unknown_fields)]
pub struct ActivityQuery {
    /// Activities per page, 1 to 200; 50 by default.
    #[param(minimum = 1, maximum = 200)]
    pub limit: Option<usize>,
    /// `nextCursor` of the previous page.
    pub cursor: Option<String>,
}

/// What happened to the object.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
#[serde(rename_all = "lowercase")]
pub enum ActivityEventDto {
    Created,
    Changed,
    Deleted,
    /// A placeholder was added.
    Added,
    /// A user joined, came back, or took over a placeholder (`before` is
    /// the placeholder).
    Joined,
    /// The member left on their own.
    Left,
    /// Someone else (the actor) removed the member.
    Removed,
    /// The user deleted their account; the member stays as a placeholder
    /// with their name, and is the actor.
    #[serde(rename = "account_deleted")]
    AccountDeleted,
}

/// A field the change touched.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub enum ActivityFieldDto {
    /// A group's, placeholder's or category's name; users rename their
    /// account outside the group.
    Name,
    BaseCurrency,
    MembersCanInvite,
    MembersCanManageMembers,
    MembersCanEditAllEntries,
    /// How far AI agents may go in the group (ADR 0012).
    AiAccess,
    Role,
    Title,
    Category,
    /// When an expense was spent or a payment made.
    Date,
    /// The amount, its currency or the exchange rate.
    Amount,
    /// Who paid, or how much each of several payers paid.
    Payers,
    /// Who shares in it, the split method, or the values entered.
    Shares,
    Note,
    /// Who sent a payment.
    From,
    /// Who received a payment.
    To,
}

/// The group's settings.
// One flag per permission; see `domain::GroupPermissions`.
#[allow(clippy::struct_excessive_bools)]
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct GroupSnapshotResponse {
    pub name: String,
    #[schema(example = "EUR")]
    pub base_currency: String,
    pub members_can_invite: bool,
    pub members_can_manage_members: bool,
    pub members_can_edit_all_entries: bool,
    /// Servers before 0.1.0-rc.11 leave it out; read it as `add`.
    pub ai_access: Option<AgentAccessDto>,
}

/// A member as they were: a placeholder's name or the user's name then.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct MemberSnapshotResponse {
    pub name: String,
    pub role: MemberRole,
    pub placeholder: bool,
}

/// One of the group's own categories, or a built-in one the group deleted
/// (`deleted`) or restored (`created`).
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct CategorySnapshotResponse {
    /// For a built-in category its `key`, for clients that do not know
    /// that field.
    pub name: String,
    /// Set for built-in categories; show it in the user's language.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(nullable = false, example = "groceries")]
    pub key: Option<String>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct SnapshotPayerResponse {
    pub member_id: Uuid,
    /// In minor units of the expense's currency.
    pub amount: i64,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct SnapshotShareResponse {
    pub member_id: Uuid,
    /// In minor units of the expense's currency.
    pub amount: i64,
    /// What was entered; `null` for an equal split.
    pub value: Option<i64>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ExpenseSnapshotResponse {
    pub title: String,
    pub category_id: Option<Uuid>,
    pub spent_on: NaiveDate,
    /// In minor units of `currency`.
    pub amount: i64,
    #[schema(example = "EUR")]
    pub currency: String,
    #[schema(example = "1.0712")]
    pub exchange_rate: Option<String>,
    /// In minor units of the group's base currency.
    pub base_amount: i64,
    pub split_method: SplitMethod,
    pub note: Option<String>,
    /// Ordered by member ID.
    pub payers: Vec<SnapshotPayerResponse>,
    /// Ordered by member ID.
    pub shares: Vec<SnapshotShareResponse>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PaymentSnapshotResponse {
    pub from_member_id: Uuid,
    pub to_member_id: Uuid,
    /// In minor units of `currency`.
    pub amount: i64,
    #[schema(example = "EUR")]
    pub currency: String,
    #[schema(example = "1.0712")]
    pub exchange_rate: Option<String>,
    /// In minor units of the group's base currency.
    pub base_amount: i64,
    pub paid_on: NaiveDate,
    pub note: Option<String>,
}

/// An object's state, told apart by `type`.
#[derive(Debug, Serialize, ToSchema)]
#[serde(tag = "type", rename_all = "lowercase")]
pub enum SnapshotResponse {
    Group(GroupSnapshotResponse),
    Member(MemberSnapshotResponse),
    Category(CategorySnapshotResponse),
    Expense(ExpenseSnapshotResponse),
    Payment(PaymentSnapshotResponse),
}

/// One change in the group.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ActivityResponse {
    pub id: i64,
    pub at: DateTime<Utc>,
    /// The member who acted, also if they left since; `null` if nobody
    /// did, such as a placeholder added by an account deleted since.
    pub actor_id: Option<Uuid>,
    /// The AI app or agent key the actor made the change through (ADR
    /// 0012); `null` if they made it themselves.
    pub agent: Option<ActivityAgentResponse>,
    pub event: ActivityEventDto,
    /// The group, member, category, expense or payment, by `after.type`.
    pub object_id: Uuid,
    /// The state before the change; `null` for objects created and for
    /// the first change of objects older than the log.
    pub before: Option<SnapshotResponse>,
    /// The state after the change; for deletions, as it was deleted.
    pub after: SnapshotResponse,
    /// For `changed` and `joined`: the fields that differ from `before`.
    /// A new amount spread over the same people is `amount` only.
    pub changes: Vec<ActivityFieldDto>,
}

/// What kind of agent made a change.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub enum ActivityAgentKindDto {
    /// An AI app the actor signed in to Schplitt with.
    App,
    /// One of the actor's agent keys.
    Key,
}

/// The agent a change came through.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ActivityAgentResponse {
    pub kind: ActivityAgentKindDto,
    /// For apps: the name the actor approved, such as `Claude (claude.ai)`.
    /// The app chose it; show it as text.
    pub name: Option<String>,
}

impl From<ActingAgent> for ActivityAgentResponse {
    fn from(agent: ActingAgent) -> Self {
        match agent {
            ActingAgent::App { name } => Self {
                kind: ActivityAgentKindDto::App,
                name: Some(name),
            },
            ActingAgent::Key => Self {
                kind: ActivityAgentKindDto::Key,
                name: None,
            },
        }
    }
}

/// A member a page names, with their current name.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ActivityMemberResponse {
    pub id: Uuid,
    /// A placeholder's own name, or the name from the user's account.
    pub display_name: String,
    /// Left or was removed.
    pub removed: bool,
}

/// A page of the activity log, with everyone and every category it names.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ActivityPageResponse {
    /// Newest first.
    pub activities: Vec<ActivityResponse>,
    /// Pass it as `cursor` to get the next page; `null` on the last one.
    pub next_cursor: Option<String>,
    /// The actors and the members in the snapshots, including those who
    /// left, which the group itself no longer lists.
    pub members: Vec<ActivityMemberResponse>,
    /// The categories in the snapshots, including deleted ones.
    pub categories: Vec<CategoryResponse>,
}

/// Who changed what in the group, newest first, page by page.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/activities",
    tag = "activities",
    operation_id = "listActivities",
    params(("groupId" = Uuid, Path, description = "The group's ID"), ActivityQuery),
    responses(
        (status = OK, description = "A page of the group's activity log", body = ActivityPageResponse),
        (status = BAD_REQUEST, description = "A parameter is malformed", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_limit` or `invalid_cursor`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_activities(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    QueryParams(query): QueryParams<ActivityQuery>,
) -> Result<Json<ActivityPageResponse>, Problem> {
    let size = match query.limit {
        None => PageSize::default(),
        Some(limit) => PageSize::new(limit)
            .ok_or_else(|| Problem::invalid("invalid_limit", "`limit` is between 1 and 200."))?,
    };
    let before = query
        .cursor
        .as_deref()
        .map(|cursor| {
            cursor.parse::<i64>().map_err(|_| {
                Problem::invalid(
                    "invalid_cursor",
                    "Pass `nextCursor` of the previous page as it is.",
                )
            })
        })
        .transpose()?;
    let page = state
        .activities
        .execute(user.id, GroupId::from_uuid(group_id), before, size)
        .await
        .map_err(problem)?;
    Ok(Json(page.into()))
}

impl From<ActivityEvent> for ActivityEventDto {
    fn from(event: ActivityEvent) -> Self {
        match event {
            ActivityEvent::Created => Self::Created,
            ActivityEvent::Changed => Self::Changed,
            ActivityEvent::Deleted => Self::Deleted,
            ActivityEvent::Added => Self::Added,
            ActivityEvent::Joined => Self::Joined,
            ActivityEvent::Left => Self::Left,
            ActivityEvent::Removed => Self::Removed,
            ActivityEvent::AccountDeleted => Self::AccountDeleted,
        }
    }
}

impl From<ActivityField> for ActivityFieldDto {
    fn from(field: ActivityField) -> Self {
        match field {
            ActivityField::Name => Self::Name,
            ActivityField::BaseCurrency => Self::BaseCurrency,
            ActivityField::MembersCanInvite => Self::MembersCanInvite,
            ActivityField::MembersCanManageMembers => Self::MembersCanManageMembers,
            ActivityField::MembersCanEditAllEntries => Self::MembersCanEditAllEntries,
            ActivityField::AiAccess => Self::AiAccess,
            ActivityField::Role => Self::Role,
            ActivityField::Title => Self::Title,
            ActivityField::Category => Self::Category,
            ActivityField::Date => Self::Date,
            ActivityField::Amount => Self::Amount,
            ActivityField::Payers => Self::Payers,
            ActivityField::Shares => Self::Shares,
            ActivityField::Note => Self::Note,
            ActivityField::From => Self::From,
            ActivityField::To => Self::To,
        }
    }
}

impl From<Snapshot> for SnapshotResponse {
    fn from(snapshot: Snapshot) -> Self {
        match snapshot {
            Snapshot::Group(g) => Self::Group(GroupSnapshotResponse {
                name: g.name,
                base_currency: g.base_currency,
                members_can_invite: g.members_can_invite,
                members_can_manage_members: g.members_can_manage_members,
                members_can_edit_all_entries: g.members_can_edit_all_entries,
                ai_access: Some(g.ai_access.into()),
            }),
            Snapshot::Member(m) => Self::Member(MemberSnapshotResponse {
                name: m.name,
                role: m.role.into(),
                placeholder: m.placeholder,
            }),
            Snapshot::Category(CategorySnapshot::BuiltIn { key }) => {
                Self::Category(CategorySnapshotResponse {
                    name: key.clone(),
                    key: Some(key),
                })
            }
            Snapshot::Category(CategorySnapshot::Custom { name }) => {
                Self::Category(CategorySnapshotResponse { name, key: None })
            }
            Snapshot::Expense(e) => Self::Expense(ExpenseSnapshotResponse {
                title: e.title,
                category_id: e.category.map(domain::CategoryId::as_uuid),
                spent_on: e.spent_on,
                amount: e.amount,
                currency: e.currency,
                exchange_rate: e.exchange_rate,
                base_amount: e.base_amount,
                split_method: e.split_method.into(),
                note: e.note,
                payers: e
                    .payers
                    .into_iter()
                    .map(|p| SnapshotPayerResponse {
                        member_id: p.member.as_uuid(),
                        amount: p.amount,
                    })
                    .collect(),
                shares: e
                    .shares
                    .into_iter()
                    .map(|s| SnapshotShareResponse {
                        member_id: s.member.as_uuid(),
                        amount: s.amount,
                        value: s.value,
                    })
                    .collect(),
            }),
            Snapshot::Payment(p) => Self::Payment(PaymentSnapshotResponse {
                from_member_id: p.from.as_uuid(),
                to_member_id: p.to.as_uuid(),
                amount: p.amount,
                currency: p.currency,
                exchange_rate: p.exchange_rate,
                base_amount: p.base_amount,
                paid_on: p.paid_on,
                note: p.note,
            }),
        }
    }
}

impl From<Activity> for ActivityResponse {
    fn from(activity: Activity) -> Self {
        let changes = activity.changes().into_iter().map(Into::into).collect();
        Self {
            id: activity.id,
            at: activity.at,
            actor_id: activity.actor.map(domain::MemberId::as_uuid),
            agent: activity.agent.map(Into::into),
            event: activity.event.into(),
            object_id: activity.object,
            before: activity.before.map(Into::into),
            after: activity.after.into(),
            changes,
        }
    }
}

impl From<NamedMember> for ActivityMemberResponse {
    fn from(member: NamedMember) -> Self {
        Self {
            id: member.id.as_uuid(),
            display_name: member.name,
            removed: member.removed,
        }
    }
}

impl From<ActivityPage> for ActivityPageResponse {
    fn from(page: ActivityPage) -> Self {
        Self {
            activities: page.items.into_iter().map(Into::into).collect(),
            next_cursor: page.next.map(|id| id.to_string()),
            members: page.members.into_iter().map(Into::into).collect(),
            categories: page.categories.into_iter().map(Into::into).collect(),
        }
    }
}
