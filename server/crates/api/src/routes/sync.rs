//! `/api/v1/sync`: offline clients pull what changed in a group and push
//! the changes from their outbox (ADR 0007).

use application::ports::{MutationId, PageMark, PullPage, SyncCursor};
use application::use_cases::{Change, GroupDetails, GroupError, Mutation, PulledChanges};
use axum::Json;
use axum::extract::State;
use domain::{CategoryId, ExpenseId, GroupId, MemberId, PaymentId, ReceiptId};
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, QueryParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::category::{
    AddCategoryRequest, CategoryResponse, RenameCategoryRequest, icon as category_icon,
    name as category_name,
};
use crate::routes::expense::{
    CreateExpenseRequest, ExpenseFields, ExpenseResponse, UpdateExpenseRequest,
};
use crate::routes::group::{GroupResponse, name, problem};
use crate::routes::member::AddPlaceholderRequest;
use crate::routes::payment::{
    CreatePaymentRequest, PaymentFields, PaymentResponse, UpdatePaymentRequest,
};
use crate::routes::receipt::ReceiptResponse;
use crate::state::AppState;

/// How many mutations one push may carry.
const MAX_MUTATIONS: usize = 100;

#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct PullQuery {
    /// The group's ID.
    pub group: Uuid,
    /// `cursor` of the previous pull. Left out, the pull has every expense
    /// and payment that is not deleted.
    #[serde(default)]
    pub since: Option<String>,
    /// Splits a complete pull into pages of up to this many expenses,
    /// payments and receipts each, 1 to 1000. Left out, it comes whole. An
    /// incremental pull always comes whole.
    #[param(minimum = 1, maximum = 1000)]
    #[serde(default)]
    pub limit: Option<usize>,
    /// `nextPage` of the previous page, with the same `limit` and without
    /// `since`.
    #[serde(default)]
    pub page: Option<String>,
}

/// The most objects of a kind one page of a pull may carry.
const MAX_PAGE: usize = 1000;

/// A group as it is now, with the expenses and payments that changed.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PullResponse {
    /// As `getGroup` returns it, with every member.
    pub group: GroupResponse,
    /// Every category the group's expenses can use, as `listCategories`
    /// returns them; categories missing here are deleted.
    pub categories: Vec<CategoryResponse>,
    /// Expenses that changed since `since`, ordered by ID. A pull may
    /// repeat some that came before; apply them by ID and version.
    pub expenses: Vec<ExpenseResponse>,
    /// Payments that changed since `since`, ordered by ID.
    pub payments: Vec<PaymentResponse>,
    /// Receipts of expenses that are not deleted, changed since `since`,
    /// ordered by ID; their files come from `getReceipt`.
    pub receipts: Vec<ReceiptResponse>,
    /// Expenses deleted since `since`; empty without `since`.
    pub deleted_expense_ids: Vec<Uuid>,
    /// Payments deleted since `since`; empty without `since`.
    pub deleted_payment_ids: Vec<Uuid>,
    /// Receipts deleted since `since`; empty without `since`. Receipts of
    /// deleted expenses go with them.
    pub deleted_receipt_ids: Vec<Uuid>,
    /// Pass it as `since` to the next pull.
    #[schema(example = "7581")]
    pub cursor: String,
    /// `true` without `since`, or if `since` does not fit the server's
    /// history (say, after it restored a backup): the pull has every
    /// expense and payment, so the client replaces what it stored. In
    /// pages, only all pages together have them: replace only after the
    /// last.
    pub complete: bool,
    /// Set if more pages follow: pass it as `page` to get the next one.
    /// The last page has none; its `cursor` is the one to keep, the same
    /// on every page.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub next_page: Option<String>,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct PushRequest {
    /// 1 to 100 mutations, applied one after another in this order. Each
    /// is read on its own: one that does not fit the schema fails with
    /// `invalid_mutation`, the others still apply.
    #[schema(value_type = Vec<MutationRequest>)]
    pub mutations: Vec<serde_json::Value>,
}

/// A change from a client's outbox. `type` names the operation that makes
/// it online; the body is that operation's request. Every mutation has an
/// `id` of its own, a UUID the client chooses, and the group it changes.
/// New expenses, payments, categories and placeholders bring their ID, a
/// `UUIDv7`.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(tag = "type", rename_all = "camelCase")]
pub enum MutationRequest {
    CreateExpense(CreateExpenseMutation),
    UpdateExpense(UpdateExpenseMutation),
    DeleteExpense(DeleteExpenseMutation),
    CreatePayment(CreatePaymentMutation),
    UpdatePayment(UpdatePaymentMutation),
    DeletePayment(DeletePaymentMutation),
    AddCategory(AddCategoryMutation),
    RenameCategory(RenameCategoryMutation),
    DeleteCategory(DeleteCategoryMutation),
    AddPlaceholder(AddPlaceholderMutation),
    DeleteReceipt(DeleteReceiptMutation),
    // New variants go last: the Dart client numbers them in this order.
    RemoveMember(RemoveMemberMutation),
    RestoreCategory(RestoreCategoryMutation),
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreateExpenseMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub expense_id: Uuid,
    pub expense: CreateExpenseRequest,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateExpenseMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub expense_id: Uuid,
    pub expense: UpdateExpenseRequest,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct DeleteExpenseMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub expense_id: Uuid,
    /// The version the deletion is based on.
    pub version: i64,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct CreatePaymentMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub payment_id: Uuid,
    pub payment: CreatePaymentRequest,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdatePaymentMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub payment_id: Uuid,
    pub payment: UpdatePaymentRequest,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct DeletePaymentMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub payment_id: Uuid,
    /// The version the deletion is based on.
    pub version: i64,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct AddCategoryMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub category_id: Uuid,
    pub category: AddCategoryRequest,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RenameCategoryMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub category_id: Uuid,
    pub category: RenameCategoryRequest,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct DeleteCategoryMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub category_id: Uuid,
    /// The version the deletion is based on.
    pub version: i64,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct AddPlaceholderMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub member_id: Uuid,
    pub member: AddPlaceholderRequest,
}

/// Removes a member, as `removeMember`; the app sends it when it uploads
/// a local group from which a placeholder was removed.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RemoveMemberMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub member_id: Uuid,
    /// The version the removal is based on.
    pub version: i64,
}

/// Brings back a built-in category the group deleted, as
/// `restoreCategory`.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RestoreCategoryMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub category_id: Uuid,
}

/// Receipts are uploaded online (`uploadReceipt`), but may be deleted
/// offline.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct DeleteReceiptMutation {
    pub id: Uuid,
    pub group_id: Uuid,
    pub expense_id: Uuid,
    pub receipt_id: Uuid,
    /// The version the deletion is based on.
    pub version: i64,
}

/// What became of a mutation.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
#[serde(rename_all = "lowercase")]
pub enum MutationOutcome {
    /// Applied now or by an earlier push; drop it from the outbox.
    Applied,
    /// Not applied; `problem` says why. After `version_conflict`, pull,
    /// show the user the current state and offer to apply the change
    /// again.
    Failed,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct MutationResultResponse {
    /// The mutation's `id`.
    pub id: Uuid,
    pub outcome: MutationOutcome,
    /// For `failed`: what the operation would answer online, with the
    /// same `status` and `code`.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(nullable = false)]
    pub problem: Option<ProblemBody>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PushResponse {
    /// One result per mutation, in the order they were sent.
    pub results: Vec<MutationResultResponse>,
}

/// The group as it is now, with the expenses and payments that changed
/// since the previous pull.
#[utoipa::path(
    get,
    path = "/sync/pull",
    tag = "sync",
    operation_id = "pullChanges",
    params(PullQuery),
    responses(
        (status = OK, description = "The group and what changed", body = PullResponse),
        (status = BAD_REQUEST, description = "`group` is missing or not a UUID", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member (any more): drop it", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_cursor`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn pull_changes(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    QueryParams(query): QueryParams<PullQuery>,
) -> Result<Json<PullResponse>, Problem> {
    let since = query.since.as_deref().map(cursor).transpose()?;
    let limit = match query.limit {
        Some(limit @ 1..=MAX_PAGE) => Some(limit),
        Some(_) => {
            return Err(Problem::invalid(
                "invalid_limit",
                "A page holds 1 to 1000 objects of each kind.",
            ));
        }
        None => None,
    };
    let (started, page) = match (query.page.as_deref(), limit) {
        (None, limit) => (None, limit.map(PullPage::first)),
        (Some(token), Some(limit)) if since.is_none() => {
            let (started, page) = pull_page(token, limit)?;
            (Some(started), Some(page))
        }
        (Some(_), _) => {
            return Err(Problem::invalid(
                "invalid_page",
                "Ask for the next page with `page` and the same `limit`, without `since`.",
            ));
        }
    };
    let pulled = state
        .sync
        .pull
        .execute(user.id, GroupId::from_uuid(query.group), since, page)
        .await
        .map_err(problem)?;
    Ok(Json(pull_response(pulled, started)))
}

/// Applies the changes from a client's outbox, one after another.
#[utoipa::path(
    post,
    path = "/sync/push",
    tag = "sync",
    operation_id = "pushChanges",
    request_body = PushRequest,
    responses(
        (status = OK, description = "What became of each mutation", body = PushResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`no_mutations`, `too_many_mutations`, `invalid_mutation` for a mutation without a UUID as `id`, or a body that is not an object with `mutations`", body = ProblemBody, content_type = "application/problem+json"),
        (status = INTERNAL_SERVER_ERROR, description = "The storage failed; mutations applied before are recorded, so send them all again", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn push_changes(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    JsonBody(request): JsonBody<PushRequest>,
) -> Result<Json<PushResponse>, Problem> {
    if request.mutations.is_empty() {
        return Err(Problem::invalid(
            "no_mutations",
            "A push carries at least one mutation.",
        ));
    }
    if request.mutations.len() > MAX_MUTATIONS {
        return Err(Problem::invalid(
            "too_many_mutations",
            "A push carries at most 100 mutations; send more in several pushes.",
        ));
    }
    // Every mutation needs its ID before any is applied, so that a push
    // is refused as a whole or answered for each mutation.
    let ids = request
        .mutations
        .iter()
        .map(mutation_id)
        .collect::<Result<Vec<_>, _>>()?;
    let mut results = Vec::with_capacity(ids.len());
    for (id, value) in ids.into_iter().zip(request.mutations) {
        let mutation = serde_json::from_value::<MutationRequest>(value)
            .map_err(|error| {
                Problem::invalid("invalid_mutation", "").with_detail(error.to_string())
            })
            .and_then(|request| mutation(request).1);
        let applied = match mutation {
            Ok(mutation) => match state.sync.apply.execute(user.id, &mutation).await {
                Ok(()) => Ok(()),
                Err(error @ GroupError::Storage(_)) => return Err(problem(error)),
                Err(error) => Err(problem(error)),
            },
            Err(problem) => Err(problem),
        };
        results.push(MutationResultResponse {
            id,
            outcome: if applied.is_ok() {
                MutationOutcome::Applied
            } else {
                MutationOutcome::Failed
            },
            problem: applied.err().map(Problem::into_body),
        });
    }
    Ok(Json(PushResponse { results }))
}

/// The `id` of a mutation, read before the rest of it.
fn mutation_id(value: &serde_json::Value) -> Result<Uuid, Problem> {
    value
        .get("id")
        .and_then(serde_json::Value::as_str)
        .and_then(|id| Uuid::parse_str(id).ok())
        .ok_or_else(|| {
            Problem::invalid(
                "invalid_mutation",
                "Every mutation is an object with a UUID as its `id`.",
            )
        })
}

/// A `nextPage`: the cursor of the first page, then where expenses,
/// payments and receipts go on, each `-` (from the start), `.` (done) or
/// the last ID sent.
fn page_token(cursor: SyncCursor, page: &PullPage) -> String {
    fn mark<Id: std::fmt::Display>(mark: PageMark<Id>) -> String {
        match mark {
            PageMark::Start => "-".to_owned(),
            PageMark::Done => ".".to_owned(),
            PageMark::After(id) => id.to_string(),
        }
    }
    format!(
        "{}~{}~{}~{}",
        cursor.value(),
        mark(page.expenses),
        mark(page.payments),
        mark(page.receipts)
    )
}

/// Reads a `nextPage`.
fn pull_page(token: &str, limit: usize) -> Result<(SyncCursor, PullPage), Problem> {
    fn mark<Id>(part: &str, id: fn(Uuid) -> Id) -> Option<PageMark<Id>> {
        match part {
            "-" => Some(PageMark::Start),
            "." => Some(PageMark::Done),
            uuid => uuid.parse().ok().map(|uuid| PageMark::After(id(uuid))),
        }
    }
    let invalid = || {
        Problem::invalid(
            "invalid_page",
            "Pass the `nextPage` of the previous page unchanged.",
        )
    };
    let parts: Vec<&str> = token.split('~').collect();
    let [started, expenses, payments, receipts] = parts[..] else {
        return Err(invalid());
    };
    Ok((
        cursor(started).map_err(|_| invalid())?,
        PullPage {
            limit,
            expenses: mark(expenses, ExpenseId::from_uuid).ok_or_else(invalid)?,
            payments: mark(payments, PaymentId::from_uuid).ok_or_else(invalid)?,
            receipts: mark(receipts, ReceiptId::from_uuid).ok_or_else(invalid)?,
        },
    ))
}

fn cursor(input: &str) -> Result<SyncCursor, Problem> {
    input.parse().map(SyncCursor::new).map_err(|_| {
        Problem::invalid(
            "invalid_cursor",
            "Pass the `cursor` of the previous pull unchanged.",
        )
    })
}

/// IDs that clients choose for what they create are `UUIDv7`s (ADR 0007).
fn new_id(id: Uuid) -> Result<Uuid, Problem> {
    if id.get_version_num() == 7 {
        Ok(id)
    } else {
        Err(Problem::invalid(
            "invalid_id",
            "New expenses, payments, categories and placeholders need a UUIDv7 as their ID.",
        ))
    }
}

fn remove_member(mutation: &RemoveMemberMutation) -> Change {
    Change::RemoveMember {
        id: MemberId::from_uuid(mutation.member_id),
        version: mutation.version,
    }
}

fn rename_category(m: &RenameCategoryMutation) -> Result<Change, Problem> {
    Ok(Change::RenameCategory {
        id: CategoryId::from_uuid(m.category_id),
        version: m.category.version,
        name: category_name(&m.category.name)?,
        icon: category_icon(m.category.icon.as_deref())?,
    })
}

fn restore_category(mutation: &RestoreCategoryMutation) -> Change {
    Change::RestoreCategory {
        id: CategoryId::from_uuid(mutation.category_id),
    }
}

/// The mutation's ID, and the mutation if its fields parse.
fn mutation(request: MutationRequest) -> (Uuid, Result<Mutation, Problem>) {
    let (id, group, change) = match request {
        MutationRequest::CreateExpense(m) => (m.id, m.group_id, add_expense(m)),
        MutationRequest::UpdateExpense(m) => {
            let version = m.expense.version;
            let change =
                ExpenseFields::from(m.expense)
                    .details()
                    .map(|details| Change::UpdateExpense {
                        id: ExpenseId::from_uuid(m.expense_id),
                        version,
                        details,
                    });
            (m.id, m.group_id, change)
        }
        MutationRequest::DeleteExpense(m) => (
            m.id,
            m.group_id,
            Ok(Change::DeleteExpense {
                id: ExpenseId::from_uuid(m.expense_id),
                version: m.version,
            }),
        ),
        MutationRequest::CreatePayment(m) => (m.id, m.group_id, add_payment(m)),
        MutationRequest::UpdatePayment(m) => {
            let version = m.payment.version;
            let change =
                PaymentFields::from(m.payment)
                    .details()
                    .map(|details| Change::UpdatePayment {
                        id: PaymentId::from_uuid(m.payment_id),
                        version,
                        details,
                    });
            (m.id, m.group_id, change)
        }
        MutationRequest::DeletePayment(m) => (
            m.id,
            m.group_id,
            Ok(Change::DeletePayment {
                id: PaymentId::from_uuid(m.payment_id),
                version: m.version,
            }),
        ),
        MutationRequest::AddCategory(m) => {
            let change = new_id(m.category_id).and_then(|id| {
                Ok(Change::AddCategory {
                    id: CategoryId::from_uuid(id),
                    name: category_name(&m.category.name)?,
                    icon: category_icon(m.category.icon.as_deref())?,
                })
            });
            (m.id, m.group_id, change)
        }
        MutationRequest::RenameCategory(m) => {
            let change = rename_category(&m);
            (m.id, m.group_id, change)
        }
        MutationRequest::DeleteCategory(m) => (
            m.id,
            m.group_id,
            Ok(Change::DeleteCategory {
                id: CategoryId::from_uuid(m.category_id),
                version: m.version,
            }),
        ),
        MutationRequest::DeleteReceipt(m) => (
            m.id,
            m.group_id,
            Ok(Change::DeleteReceipt {
                expense: ExpenseId::from_uuid(m.expense_id),
                id: ReceiptId::from_uuid(m.receipt_id),
                version: m.version,
            }),
        ),
        MutationRequest::RemoveMember(m) => (m.id, m.group_id, Ok(remove_member(&m))),
        MutationRequest::RestoreCategory(m) => (m.id, m.group_id, Ok(restore_category(&m))),
        MutationRequest::AddPlaceholder(m) => {
            let change = new_id(m.member_id).and_then(|id| {
                Ok(Change::AddPlaceholder {
                    id: MemberId::from_uuid(id),
                    name: name(&m.member.display_name)?,
                })
            });
            (m.id, m.group_id, change)
        }
    };
    let mutation = change.map(|change| Mutation {
        id: MutationId::from_uuid(id),
        group: GroupId::from_uuid(group),
        change,
    });
    (id, mutation)
}

fn add_expense(m: CreateExpenseMutation) -> Result<Change, Problem> {
    let id = new_id(m.expense_id)?;
    Ok(Change::AddExpense {
        id: ExpenseId::from_uuid(id),
        details: ExpenseFields::from(m.expense).details()?,
    })
}

fn add_payment(m: CreatePaymentMutation) -> Result<Change, Problem> {
    let id = new_id(m.payment_id)?;
    Ok(Change::AddPayment {
        id: PaymentId::from_uuid(id),
        details: PaymentFields::from(m.payment).details()?,
    })
}

/// `started` is the cursor of the first page if this is a later one:
/// every page of a pull ends at the same cursor.
fn pull_response(pulled: PulledChanges, started: Option<SyncCursor>) -> PullResponse {
    let changes = pulled.changes;
    let cursor = started.unwrap_or(changes.cursor);
    let next_page = changes.next_page.map(|page| page_token(cursor, &page));
    let details = GroupDetails {
        group: changes.group.group,
        members: changes.group.members,
        removed_members: changes.removed_members,
        me: pulled.me,
    };
    PullResponse {
        group: details.into(),
        categories: changes.categories.into_iter().map(Into::into).collect(),
        expenses: changes.expenses.into_iter().map(Into::into).collect(),
        payments: changes.payments.into_iter().map(Into::into).collect(),
        deleted_expense_ids: changes
            .deleted_expenses
            .into_iter()
            .map(ExpenseId::as_uuid)
            .collect(),
        deleted_payment_ids: changes
            .deleted_payments
            .into_iter()
            .map(PaymentId::as_uuid)
            .collect(),
        receipts: changes.receipts.into_iter().map(Into::into).collect(),
        deleted_receipt_ids: changes
            .deleted_receipts
            .into_iter()
            .map(ReceiptId::as_uuid)
            .collect(),
        cursor: cursor.value().to_string(),
        complete: changes.complete,
        next_page,
    }
}
