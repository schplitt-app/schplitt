//! `/api/v1/groups/{groupId}/categories`: the categories a group's
//! expenses can use (ADR 0005).

use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use domain::{Category, CategoryIcon, CategoryId, CategoryKind, CategoryName, GroupId, MemberId};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::{VersionQuery, problem};
use crate::state::AppState;

/// A category: built in, with a `key`, or the group's own, with a `name`.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct CategoryResponse {
    pub id: Uuid,
    /// Set for built-in categories, which every group has until it deletes
    /// them; clients show it in the user's language. Known keys:
    /// `groceries`, `restaurants`, `transport`, `accommodation`,
    /// `activities`, `shopping`, `household`, `rent`, `utilities`,
    /// `health`, `gifts`, `other`; clients show unknown keys as `other`.
    #[schema(example = "groceries")]
    pub key: Option<String>,
    /// Set for the group's own categories.
    #[schema(example = "Ski pass")]
    pub name: Option<String>,
    /// The icon of a group's own category, a key from
    /// `api/category-icons.json` such as `ski`; `null` for the tag and for
    /// built-in categories, which have theirs by `key`. Show unknown keys
    /// as the tag.
    #[schema(example = "ski")]
    pub icon: Option<String>,
    /// The member who added a group's own category, also after they left;
    /// `null` for built-in categories and once the creator's account is
    /// deleted.
    pub created_by: Option<Uuid>,
    /// Send it back when renaming or deleting the category; built-in ones
    /// always have the same.
    pub version: i64,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct AddCategoryRequest {
    /// 1 to 50 characters, unique in the group ignoring case.
    #[schema(example = "Ski pass")]
    pub name: String,
    /// See `CategoryResponse.icon`; left out for the tag. Servers before
    /// 0.1.0-rc.15 refuse it.
    #[serde(default)]
    #[schema(example = "ski")]
    pub icon: Option<String>,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RenameCategoryRequest {
    /// The version the change is based on.
    pub version: i64,
    /// 1 to 50 characters, unique in the group ignoring case.
    pub name: String,
    /// A new icon; left out, the category keeps its own. Servers before
    /// 0.1.0-rc.15 refuse it.
    #[serde(default)]
    pub icon: Option<String>,
}

/// The categories the group's expenses can use; deleted ones are left out.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/categories",
    tag = "categories",
    operation_id = "listCategories",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    responses(
        (status = OK, description = "The built-in categories in a fixed order, then the group's own by name", body = [CategoryResponse]),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn list_categories(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
) -> Result<Json<Vec<CategoryResponse>>, Problem> {
    let categories = state
        .categories
        .list
        .execute(user.id, GroupId::from_uuid(group_id))
        .await
        .map_err(problem)?;
    Ok(Json(categories.into_iter().map(Into::into).collect()))
}

/// Adds a category of the group's own; every member may.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/categories",
    tag = "categories",
    operation_id = "addCategory",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    request_body = AddCategoryRequest,
    responses(
        (status = CREATED, description = "The new category", body = CategoryResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`name_taken`: another category of the group has this name", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_name` or `invalid_icon`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn add_category(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<AddCategoryRequest>,
) -> Result<(StatusCode, Json<CategoryResponse>), Problem> {
    let name = name(&request.name)?;
    let icon = icon(request.icon.as_deref())?;
    let category = state
        .categories
        .add
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            None,
            &name,
            icon.as_ref(),
        )
        .await
        .map_err(problem)?;
    Ok((StatusCode::CREATED, Json(category.into())))
}

/// Renames a category of the group's own, or changes its icon.
#[utoipa::path(
    patch,
    path = "/groups/{groupId}/categories/{categoryId}",
    tag = "categories",
    operation_id = "renameCategory",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("categoryId" = Uuid, Path, description = "The category's ID"),
    ),
    request_body = RenameCategoryRequest,
    responses(
        (status = OK, description = "The renamed category", body = CategoryResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the categories they added", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or category, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the category; `name_taken`: another category of the group has this name", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_name`, `invalid_icon` or `built_in_category`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn rename_category(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, category_id)): PathParams<(Uuid, Uuid)>,
    JsonBody(request): JsonBody<RenameCategoryRequest>,
) -> Result<Json<CategoryResponse>, Problem> {
    let name = name(&request.name)?;
    let icon = icon(request.icon.as_deref())?;
    let category = state
        .categories
        .rename
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            CategoryId::from_uuid(category_id),
            request.version,
            &name,
            icon.as_ref(),
        )
        .await
        .map_err(problem)?;
    Ok(Json(category.into()))
}

/// Deletes a category, the group's own or a built-in one.
#[utoipa::path(
    delete,
    path = "/groups/{groupId}/categories/{categoryId}",
    tag = "categories",
    operation_id = "deleteCategory",
    description = "Deletes a category of the group's own, or a built-in one for this \
        group. Its expenses keep no category and get a new version. Built-in ones can be \
        restored; deleting them again succeeds, whatever the `version`.",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("categoryId" = Uuid, Path, description = "The category's ID"),
        VersionQuery,
    ),
    responses(
        (status = NO_CONTENT, description = "The category is deleted"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the categories they added", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or category, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`version_conflict`: someone changed the category", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_category(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, category_id)): PathParams<(Uuid, Uuid)>,
    QueryParams(query): QueryParams<VersionQuery>,
) -> Result<StatusCode, Problem> {
    state
        .categories
        .delete
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            CategoryId::from_uuid(category_id),
            query.version,
        )
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Brings back a built-in category the group deleted.
#[utoipa::path(
    post,
    path = "/groups/{groupId}/categories/{categoryId}/restore",
    tag = "categories",
    operation_id = "restoreCategory",
    description = "Brings back a built-in category the group deleted. Expenses that lost it \
        stay without one. Restoring a category that is not deleted succeeds too.",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("categoryId" = Uuid, Path, description = "The built-in category's ID"),
    ),
    responses(
        (status = OK, description = "The category", body = CategoryResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "The group lets members change only the categories they added", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or built-in category, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn restore_category(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, category_id)): PathParams<(Uuid, Uuid)>,
) -> Result<Json<CategoryResponse>, Problem> {
    let category = state
        .categories
        .restore
        .execute(
            user.id,
            GroupId::from_uuid(group_id),
            CategoryId::from_uuid(category_id),
        )
        .await
        .map_err(problem)?;
    Ok(Json(category.into()))
}

pub(crate) fn icon(input: Option<&str>) -> Result<Option<CategoryIcon>, Problem> {
    input
        .map(|key| {
            CategoryIcon::parse(key).map_err(|_| {
                Problem::invalid(
                    "invalid_icon",
                    "An icon is a key of 1 to 30 lowercase letters, digits and underscores.",
                )
            })
        })
        .transpose()
}

pub(crate) fn name(input: &str) -> Result<CategoryName, Problem> {
    CategoryName::parse(input).map_err(|_| {
        Problem::invalid(
            "invalid_name",
            "Category names have 1 to 50 characters, without characters that are not shown.",
        )
    })
}

impl From<Category> for CategoryResponse {
    fn from(category: Category) -> Self {
        let (key, name, icon) = match category.kind {
            CategoryKind::BuiltIn { key } => (Some(key), None, None),
            CategoryKind::Custom { name, icon } => (
                None,
                Some(name.into_string()),
                icon.map(|icon| icon.as_str().to_owned()),
            ),
        };
        Self {
            id: category.id.as_uuid(),
            key,
            name,
            icon,
            created_by: category.created_by.map(MemberId::as_uuid),
            version: category.version,
        }
    }
}
