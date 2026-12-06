//! `/api/v1/groups/{groupId}/balances`: who owes whom, and the transfers
//! that settle it (ADR 0003, ADR 0005).

use axum::Json;
use axum::extract::State;
use domain::{Balances, GroupId};
use serde::Serialize;
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::problem;
use crate::state::AppState;

/// One member's net balance.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct BalanceResponse {
    /// May be a removed member: their balance stays until it is settled.
    pub member_id: Uuid,
    /// In minor units of the base currency. Positive: the group owes the
    /// member money; negative: the member owes the group.
    pub amount: i64,
}

/// A payment that settles (part of) the balances.
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct TransferResponse {
    pub from_member_id: Uuid,
    pub to_member_id: Uuid,
    /// In minor units of the base currency.
    pub amount: i64,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct BalancesResponse {
    /// The group's base currency; all amounts are in it.
    #[schema(example = "EUR")]
    pub currency: String,
    /// Members whose balance is not zero, ordered by member ID; they add
    /// up to zero.
    pub balances: Vec<BalanceResponse>,
    /// Suggested transfers that bring every balance to zero, at most one
    /// transfer fewer than members with a balance. Debtors pay creditors
    /// they were with in an expense or a payment where they can; the
    /// largest debtor pays the largest creditor otherwise (ADR 0003).
    /// Record one as a payment once it is made.
    pub transfers: Vec<TransferResponse>,
}

/// Who owes whom in the group, and how to settle it.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/balances",
    tag = "balances",
    operation_id = "getBalances",
    params(("groupId" = Uuid, Path, description = "The group's ID")),
    responses(
        (status = OK, description = "The balances and suggested transfers", body = BalancesResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group, or the user is not a member", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_balances(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(group_id): PathParams<Uuid>,
) -> Result<Json<BalancesResponse>, Problem> {
    let balances = state
        .balances
        .execute(user.id, GroupId::from_uuid(group_id))
        .await
        .map_err(problem)?;
    Ok(Json(balances.into()))
}

impl From<Balances> for BalancesResponse {
    fn from(balances: Balances) -> Self {
        Self {
            currency: balances.currency().code().to_owned(),
            balances: balances
                .iter()
                .map(|(member, amount)| BalanceResponse {
                    member_id: member.as_uuid(),
                    amount: amount.minor(),
                })
                .collect(),
            transfers: balances
                .transfers()
                .into_iter()
                .map(|transfer| TransferResponse {
                    from_member_id: transfer.from.as_uuid(),
                    to_member_id: transfer.to.as_uuid(),
                    amount: transfer.amount.minor(),
                })
                .collect(),
        }
    }
}
