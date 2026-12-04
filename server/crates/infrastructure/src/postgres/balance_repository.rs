//! `BalanceRepository` adapter: net balances added up by `PostgreSQL`
//! (ADR 0005).

use application::ports::{BalanceRepository, RepositoryError};
use async_trait::async_trait;
use domain::{Balances, Currency, GroupId, MemberId};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::storage;

pub struct PgBalanceRepository {
    pool: PgPool,
}

impl PgBalanceRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Payers get the expense, participants owe their share; senders get
/// the payment, receivers owe it. Everything in the base currency, from
/// entries that are not deleted. The group's base currency comes from the
/// same statement and so from the same snapshot as the sums; a group
/// without balances gives one row without a member. The amounts are
/// limited (ADR 0005), so the sums fit `bigint`.
const BALANCES: &str = "
    WITH movements (member_id, amount) AS (
        SELECT p.member_id, p.base_amount
        FROM expense_payers p JOIN expenses e ON e.id = p.expense_id
        WHERE p.group_id = $1 AND e.deleted_at IS NULL
        UNION ALL
        SELECT s.member_id, -s.base_amount
        FROM expense_shares s JOIN expenses e ON e.id = s.expense_id
        WHERE s.group_id = $1 AND e.deleted_at IS NULL
        UNION ALL
        SELECT m.member_id, m.amount
        FROM settlements t
        CROSS JOIN LATERAL (VALUES (t.from_member_id, t.base_amount),
                                   (t.to_member_id, -t.base_amount)) AS m (member_id, amount)
        WHERE t.group_id = $1 AND t.deleted_at IS NULL
    ), net AS (
        SELECT member_id, sum(amount)::bigint AS balance
        FROM movements
        GROUP BY member_id
        HAVING sum(amount) <> 0
    )
    SELECT g.base_currency, net.member_id, net.balance
    FROM groups g LEFT JOIN net ON true
    WHERE g.id = $1 AND g.deleted_at IS NULL
    ORDER BY net.member_id";

#[async_trait]
impl BalanceRepository for PgBalanceRepository {
    async fn balances(&self, group: GroupId) -> Result<Option<Balances>, RepositoryError> {
        let rows: Vec<(String, Option<Uuid>, Option<i64>)> = sqlx::query_as(BALANCES)
            .bind(group.as_uuid())
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        let Some((code, _, _)) = rows.first() else {
            return Ok(None);
        };
        let currency = Currency::from_code(code).map_err(storage)?;
        let net = rows.iter().filter_map(|(_, member, balance)| {
            Some((MemberId::from_uuid((*member)?), (*balance)?))
        });
        Balances::from_net(currency, net).map(Some).map_err(storage)
    }
}

#[cfg(test)]
mod tests;
