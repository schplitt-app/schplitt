//! `/api/v1/groups`: the signed-in user's groups and their settings.

use application::ports::{GroupSummary, NewCategory, NewGroup};
use application::use_cases::{GroupDetails, GroupError, GroupUpdate};
use axum::Json;
use axum::extract::State;
use axum::http::{StatusCode, header};
use axum::response::IntoResponse;
use domain::{
    AgentAccess, CategoryId, Currency, EntryError, GroupId, GroupPermissions, MemberId, Name,
};
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::agent_settings::AgentAccessDto;
use crate::routes::member::{MemberResponse, MemberRole};
use crate::state::AppState;

/// A group in the list of the user's groups.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct GroupSummaryResponse {
    pub id: Uuid,
    pub name: String,
    /// ISO 4217 code; balances are in this currency.
    #[schema(example = "EUR")]
    pub base_currency: String,
    /// The user's role in the group.
    pub role: MemberRole,
    /// The user's net balance in the base currency, in minor units:
    /// positive if they get money, negative if they owe, 0 if settled up.
    /// Servers before 0.1.0-rc.10 leave it out.
    #[schema(example = -2550)]
    pub balance: Option<i64>,
    pub version: i64,
}

/// What members who are not owners may do; owners may always do all of it.
#[derive(Debug, Clone, Copy, Serialize, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct Permissions {
    /// Create invite links.
    pub members_can_invite: bool,
    /// Add, rename and remove placeholders, and remove members who are not
    /// owners.
    pub members_can_manage_members: bool,
    /// Change and delete every expense and payment, not only those they
    /// created or paid.
    pub members_can_edit_all_entries: bool,
}

/// A group with its members, as the signed-in user sees it.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct GroupResponse {
    pub id: Uuid,
    pub name: String,
    #[schema(example = "EUR")]
    pub base_currency: String,
    pub permissions: Permissions,
    /// How far the members' AI agents may go in the group (ADR 0012): the
    /// MCP endpoint and system assistants' app actions. Each member's own
    /// limit may lower it further. Servers before 0.1.0-rc.11 leave it
    /// out; read it as `add`.
    pub ai_access: Option<AgentAccessDto>,
    /// `true`: categories have an icon, and `createGroup` takes
    /// `categories`. Servers before 0.1.0-rc.15 leave it out and refuse
    /// both.
    pub category_icons: Option<bool>,
    /// Send it back when changing or deleting the group.
    pub version: i64,
    /// The signed-in user's own member.
    pub me: Uuid,
    /// Current members, and removed members who still pay or share in an
    /// expense or payment (`removed: true`), ordered by ID.
    pub members: Vec<MemberResponse>,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreateGroupRequest {
    /// An ID (UUID version 7) for a group the app made on the device (ADR 0007); the
    /// server picks one if it is left out.
    #[serde(default)]
    pub id: Option<Uuid>,
    /// An ID for the creator's member, chosen like `id`.
    #[serde(default)]
    pub member_id: Option<Uuid>,
    /// 1 to 100 characters.
    #[schema(example = "Rome 2027")]
    pub name: String,
    /// ISO 4217 code; it cannot change once the group has expenses or
    /// payments.
    #[schema(example = "EUR")]
    pub base_currency: String,
    /// Defaults to everything allowed.
    #[serde(default)]
    pub permissions: Option<Permissions>,
    /// Defaults to `add`: agents read and record, but change nothing.
    #[serde(default)]
    pub ai_access: Option<AgentAccessDto>,
    /// The categories of a group the app made on the device, with their
    /// IDs; left out, the group gets the host's categories in the user's
    /// language. Servers before 0.1.0-rc.15 refuse it.
    #[serde(default)]
    pub categories: Option<Vec<NewCategoryRequest>>,
}

/// A category a new group starts with.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct NewCategoryRequest {
    /// A UUID version 7 the app chose.
    pub id: Uuid,
    /// 1 to 50 characters, unique in the group ignoring case.
    pub name: String,
    /// See `CategoryResponse.icon`.
    #[serde(default)]
    pub icon: Option<String>,
    /// The key of the host's category it copies, such as `groceries`, for
    /// the app's default categories: then it has no creator, and older
    /// clients that name the former built-in category of that key get it.
    #[serde(default)]
    #[schema(example = "groceries")]
    pub template: Option<String>,
}

/// Fields left out stay as they are.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateGroupRequest {
    /// The version the change is based on.
    pub version: i64,
    #[serde(default)]
    pub name: Option<String>,
    #[serde(default)]
    pub base_currency: Option<String>,
    #[serde(default)]
    pub permissions: Option<Permissions>,
    /// Owners only, like the permissions.
    #[serde(default)]
    pub ai_access: Option<AgentAccessDto>,
}

/// The version a deletion is based on.
#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct VersionQuery {
    /// The version the client last saw.
    pub version: i64,
}

/// The signed-in user's groups.
#[utoipa::path(
    get,
    path = "/groups",
    tag = "groups",
    operation_id = "listGroups",
    responses(
        (status = OK, description = "The user's groups, ordered by name", body = [GroupSummaryResponse]),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_groups(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
) -> Result<Json<Vec<GroupSummaryResponse>>, Problem> {
    let groups = state.groups.list.execute(user.id).await.map_err(problem)?;
    Ok(Json(groups.into_iter().map(summary).collect()))
}

/// Creates a group with the signed-in user as its owner.
#[utoipa::path(
    post,
    path = "/groups",
    tag = "groups",
    operation_id = "createGroup",
    request_body = CreateGroupRequest,
    responses(
        (status = CREATED, description = "The new group; the user is its owner", body = GroupResponse,
            headers(("Location" = String, description = "The group's URL"))),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`id_taken`: a group, member or category with the chosen ID exists or existed; `name_taken`: two categories have the same name; `too_many_groups`: the user is in as many groups as the server allows", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "Invalid name or currency, `invalid_icon`, `invalid_template`, or `invalid_id`: a chosen ID that is no UUIDv7", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn create_group(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    JsonBody(request): JsonBody<CreateGroupRequest>,
) -> Result<impl IntoResponse, Problem> {
    let group = NewGroup {
        id: request
            .id
            .map(chosen_id)
            .transpose()?
            .map(GroupId::from_uuid),
        owner_member: request
            .member_id
            .map(chosen_id)
            .transpose()?
            .map(MemberId::from_uuid),
        name: name(&request.name)?,
        base_currency: currency(&request.base_currency)?,
        permissions: GroupPermissions {
            ai_access: request.ai_access.map_or(AgentAccess::DEFAULT, Into::into),
            ..request
                .permissions
                .map_or_else(GroupPermissions::default, Into::into)
        },
        categories: request
            .categories
            .iter()
            .flatten()
            .map(|category| {
                Ok(NewCategory {
                    id: Some(CategoryId::from_uuid(chosen_id(category.id)?)),
                    name: crate::routes::category::name(&category.name)?,
                    icon: crate::routes::category::icon(category.icon.as_deref())?,
                    template: category.template.as_deref().map(template).transpose()?,
                })
            })
            .collect::<Result<_, Problem>>()?,
    };
    let created = state
        .groups
        .create
        .execute(&user, &group, request.categories.is_some())
        .await
        .map_err(problem)?;
    let location = format!("/api/v1/groups/{}", created.group.id);
    Ok((
        StatusCode::CREATED,
        [(header::LOCATION, location)],
        Json(GroupResponse::from(created)),
    ))
}

/// A template key: 1 to 50 lowercase letters, digits and underscores,
/// starting with a letter, as the database takes it.
fn template(key: &str) -> Result<String, Problem> {
    let mut chars = key.chars();
    let valid = key.len() <= 50
        && chars.next().is_some_and(|c| c.is_ascii_lowercase())
        && chars.all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_');
    if valid {
        Ok(key.to_owned())
    } else {
        Err(Problem::invalid(
            "invalid_template",
            "A template is a key of lowercase letters, digits and underscores.",
        ))
    }
}

/// IDs that clients choose are `UUIDv7`s (ADR 0007).
fn chosen_id(id: Uuid) -> Result<Uuid, Problem> {
    if id.get_version_num() == 7 {
        Ok(id)
    } else {
        Err(Problem::invalid(
            "invalid_id",
            "A group made on a device needs UUIDv7s as its, its member's and its categories' IDs.",
        ))
    }
}

/// A group with its members.
#[utoipa::path(
    get,
    path = "/groups/{groupId}",
    tag = "groups",
    operation_id = "getGroup",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    responses(
        (status = OK, description = "The group with its members", body = GroupResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_group(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
) -> Result<Json<GroupResponse>, Problem> {
    let details = state
        .groups
        .get
        .execute(user.id, GroupId::from_uuid(group_id))
        .await
        .map_err(problem)?;
    Ok(Json(details.into()))
}

/// Changes the group's name, base currency or permissions (owners only).
#[utoipa::path(
    patch,
    path = "/groups/{groupId}",
    tag = "groups",
    operation_id = "updateGroup",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = UpdateGroupRequest,
    responses(
        (status = OK, description = "The changed group", body = GroupResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "Only owners change the settings", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the group; `base_currency_locked`: the group has expenses or payments", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "Invalid name or currency", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_group(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<UpdateGroupRequest>,
) -> Result<Json<GroupResponse>, Problem> {
    let update = GroupUpdate {
        version: request.version,
        name: request.name.as_deref().map(name).transpose()?,
        base_currency: request.base_currency.as_deref().map(currency).transpose()?,
        permissions: request.permissions.map(Into::into),
        ai_access: request.ai_access.map(Into::into),
    };
    let details = state
        .groups
        .update
        .execute(user.id, GroupId::from_uuid(group_id), update)
        .await
        .map_err(problem)?;
    Ok(Json(details.into()))
}

/// Deletes the group for all its members (owners only).
#[utoipa::path(
    delete,
    path = "/groups/{groupId}",
    tag = "groups",
    operation_id = "deleteGroup",
    params(("groupId" = Uuid, Path, description = "The group's ID"), VersionQuery),
    responses(
        (status = NO_CONTENT, description = "The group is deleted for all members"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "Only owners delete the group", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the group", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_group(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    QueryParams(query): QueryParams<VersionQuery>,
) -> Result<StatusCode, Problem> {
    state
        .groups
        .delete
        .execute(user.id, GroupId::from_uuid(group_id), query.version)
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// The problem for a failed use case within a group.
pub(crate) fn problem(error: GroupError) -> Problem {
    match error {
        GroupError::NotFound => Problem::not_found(),
        GroupError::Forbidden => Problem::forbidden("Your role in this group does not allow this."),
        GroupError::VersionConflict => Problem::conflict(
            "version_conflict",
            "Someone changed it in the meantime; load it again and reapply the change.",
        ),
        GroupError::LastOwner => Problem::conflict(
            "last_owner",
            "A group needs an owner: make another member an owner first, or delete the group.",
        ),
        GroupError::HasEntries => Problem::conflict(
            "base_currency_locked",
            "The base currency cannot change once the group has expenses or payments.",
        ),
        GroupError::NotAPlaceholder => Problem::invalid(
            "not_a_placeholder",
            "Only placeholders can be renamed; members with an account use its name.",
        ),
        GroupError::PlaceholderCannotOwn => Problem::invalid(
            "placeholder_cannot_own",
            "Only members with an account can be owners.",
        ),
        GroupError::CategoryNameTaken => Problem::conflict(
            "name_taken",
            "Another category of the group has this name, ignoring case.",
        ),
        GroupError::InvalidEntry(error) => expense_problem(&error),
        GroupError::UnknownMember => Problem::invalid(
            "unknown_member",
            "Everyone an entry names must be a member of the group. Expenses may keep \
             members who left but cannot add them; payments may name them.",
        ),
        GroupError::UnknownCategory => Problem::invalid(
            "unknown_category",
            "The category is deleted or belongs to another group.",
        ),
        GroupError::BaseCurrencyChanged => Problem::conflict(
            "base_currency_changed",
            "The group's base currency changed in the meantime; load the group again.",
        ),
        GroupError::IdTaken => Problem::conflict(
            "id_taken",
            "An object with this ID exists or existed: a new one sent again after it was \
             applied. Drop the mutation and pull.",
        ),
        GroupError::NotAReceipt => Problem::invalid(
            "not_a_receipt",
            "Receipts are JPEG, PNG, HEIC or PDF files; the server goes by their content.",
        ),
        GroupError::ReceiptTooLarge => Problem::too_large(
            "receipt_too_large",
            "The receipt is larger than the server takes; compress it first.",
        ),
        GroupError::TooManyReceipts => Problem::conflict(
            "too_many_receipts",
            "An expense has at most 10 receipts; delete one first.",
        ),
        GroupError::TooManyUploads(wait) => Problem::too_many_requests(
            wait.to_std().unwrap_or_default(),
        )
        .code("too_many_uploads")
        .detail("You added as many receipts as the server allows in an hour; wait as long as `Retry-After` says."),
        GroupError::GroupFull => Problem::conflict(
            "group_full",
            "The group has as many members as it may have; remove one first.",
        ),
        GroupError::TooManyGroups => too_many_groups(),
        GroupError::TooManyInvites => Problem::conflict(
            "too_many_invites",
            "A group has at most 50 open invites; revoke one first.",
        ),
        GroupError::NotRemindable => Problem::conflict(
            "not_remindable",
            "Only members with an account other than yourself can be reminded.",
        ),
        GroupError::NothingOwed => Problem::conflict(
            "nothing_owed",
            "Nobody of them pays anything in the settlement; a single reminder goes only \
             to someone who pays you.",
        ),
        GroupError::RemindedRecently(wait) => Problem::too_many_requests(
            wait.to_std().unwrap_or_default(),
        )
        .code("reminded_recently")
        .detail("You reminded them within the last 24 hours; wait as long as `Retry-After` says."),
        GroupError::Storage(error) => {
            tracing::error!(error = ?error, "cannot access the groups");
            Problem::internal()
        }
    }
}

fn expense_problem(error: &EntryError) -> Problem {
    match error {
        EntryError::InvalidAmount => Problem::invalid(
            "invalid_amount",
            "Amounts are positive whole numbers of minor units, at most 10^12, also converted \
             into the base currency. A tiny expense may convert to 0; a payment may not.",
        ),
        EntryError::RateRequired => Problem::invalid(
            "exchange_rate_required",
            "The server has no ECB reference rate for this currency near this day; \
             enter `exchangeRate`.",
        ),
        EntryError::RateNotAllowed => Problem::invalid(
            "exchange_rate_not_allowed",
            "An entry in the group's base currency takes no `exchangeRate`.",
        ),
        EntryError::InvalidRate(_) => invalid_exchange_rate(),
        EntryError::InvalidSplit(_) => invalid_split(),
        EntryError::InvalidPayers(_) => invalid_payers(),
        EntryError::SameMember => {
            Problem::invalid("same_member", "A payment goes from one member to another.")
        }
    }
}

pub(crate) fn invalid_exchange_rate() -> Problem {
    Problem::invalid(
        "invalid_exchange_rate",
        "Exchange rates are positive decimals below 10^10 with at most 10 decimal places, \
         written as digits with an optional point, such as \"0.9234\".",
    )
}

pub(crate) fn invalid_split() -> Problem {
    Problem::invalid(
        "invalid_split",
        "Every participant appears once. An equal split takes no values; the other methods \
         need a positive value for everyone. Percentages add up to 10000 basis points, \
         fixed amounts to the amount.",
    )
}

pub(crate) fn invalid_payers() -> Problem {
    Problem::invalid(
        "invalid_payers",
        "An expense has at least one payer. Every payer appears once with a positive amount, \
         and the amounts add up to the amount.",
    )
}

pub(crate) fn name(input: &str) -> Result<Name, Problem> {
    Name::parse(input).map_err(|_| {
        Problem::invalid(
            "invalid_name",
            "Names have 1 to 100 characters, without characters that are not shown.",
        )
    })
}

pub(crate) fn currency(code: &str) -> Result<Currency, Problem> {
    Currency::from_code(code).map_err(|_| {
        Problem::invalid(
            "unknown_currency",
            "The currency must be a circulating ISO 4217 code in capitals, such as EUR.",
        )
    })
}

pub(crate) fn summary(summary: GroupSummary) -> GroupSummaryResponse {
    GroupSummaryResponse {
        id: summary.group.id.as_uuid(),
        name: summary.group.name.into_string(),
        base_currency: summary.group.base_currency.code().to_owned(),
        role: summary.role.into(),
        balance: Some(summary.balance),
        version: summary.group.version,
    }
}

impl From<GroupDetails> for GroupResponse {
    fn from(details: GroupDetails) -> Self {
        let removed = details
            .removed_members
            .into_iter()
            .map(|member| MemberResponse {
                removed: true,
                ..member.into()
            });
        let mut members: Vec<MemberResponse> = details
            .members
            .into_iter()
            .map(Into::into)
            .chain(removed)
            .collect();
        members.sort_by_key(|member| member.id);
        Self {
            id: details.group.id.as_uuid(),
            name: details.group.name.into_string(),
            base_currency: details.group.base_currency.code().to_owned(),
            permissions: details.group.permissions.into(),
            ai_access: Some(details.group.permissions.ai_access.into()),
            category_icons: Some(true),
            version: details.group.version,
            me: details.me.as_uuid(),
            members,
        }
    }
}

/// The API's permissions carry no `ai_access`; it comes on its own
/// and replaces this default where the request names it.
impl From<Permissions> for GroupPermissions {
    fn from(permissions: Permissions) -> Self {
        Self {
            members_can_invite: permissions.members_can_invite,
            members_can_manage_members: permissions.members_can_manage_members,
            members_can_edit_all_entries: permissions.members_can_edit_all_entries,
            ai_access: AgentAccess::DEFAULT,
        }
    }
}

impl From<GroupPermissions> for Permissions {
    fn from(permissions: GroupPermissions) -> Self {
        Self {
            members_can_invite: permissions.members_can_invite,
            members_can_manage_members: permissions.members_can_manage_members,
            members_can_edit_all_entries: permissions.members_can_edit_all_entries,
        }
    }
}

/// The user is in as many groups as the server allows (`MAX_GROUPS_PER_USER`).
pub(crate) fn too_many_groups() -> Problem {
    Problem::conflict(
        "too_many_groups",
        "You are in as many groups as this server allows; leave one first.",
    )
}
