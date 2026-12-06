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
/// limited (ADR 0005), so the sums fit `bigint`. Each member with a
/// balance also gets the others who were with them in such an entry, so
/// the transfers can prefer them (ADR 0003); members at zero take part in
/// no transfer, so they need none.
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
    ), present (kind, entry_id, member_id) AS (
        SELECT 'expense', p.expense_id, p.member_id
        FROM expense_payers p JOIN expenses e ON e.id = p.expense_id
        WHERE p.group_id = $1 AND e.deleted_at IS NULL
        UNION
        SELECT 'expense', s.expense_id, s.member_id
        FROM expense_shares s JOIN expenses e ON e.id = s.expense_id
        WHERE s.group_id = $1 AND e.deleted_at IS NULL
        UNION
        SELECT 'payment', t.id, m.member_id
        FROM settlements t
        CROSS JOIN LATERAL (VALUES (t.from_member_id), (t.to_member_id)) AS m (member_id)
        WHERE t.group_id = $1 AND t.deleted_at IS NULL
    ), acquaintances (member_id, others) AS (
        SELECT own.member_id, array_agg(DISTINCT other.member_id)
        FROM present own
        JOIN present other USING (kind, entry_id)
        WHERE other.member_id <> own.member_id
        GROUP BY own.member_id
    ), net AS (
        SELECT member_id, sum(amount)::bigint AS balance
        FROM movements
        GROUP BY member_id
        HAVING sum(amount) <> 0
    )
    SELECT g.base_currency, net.member_id, net.balance,
           coalesce(a.others, '{}') AS acquaintances
    FROM groups g
    LEFT JOIN net ON true
    LEFT JOIN acquaintances a ON a.member_id = net.member_id
    WHERE g.id = $1 AND g.deleted_at IS NULL
    ORDER BY net.member_id";

#[async_trait]
impl BalanceRepository for PgBalanceRepository {
    async fn balances(&self, group: GroupId) -> Result<Option<Balances>, RepositoryError> {
        let rows: Vec<(String, Option<Uuid>, Option<i64>, Vec<Uuid>)> = sqlx::query_as(BALANCES)
            .bind(group.as_uuid())
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        let Some((code, _, _, _)) = rows.first() else {
            return Ok(None);
        };
        let currency = Currency::from_code(code).map_err(storage)?;
        let net = rows.iter().filter_map(|(_, member, balance, _)| {
            Some((MemberId::from_uuid((*member)?), (*balance)?))
        });
        let pairs = rows.iter().flat_map(|(_, member, _, others)| {
            let member = member.map(MemberId::from_uuid);
            others
                .iter()
                .filter_map(move |&other| Some((member?, MemberId::from_uuid(other))))
        });
        let balances = Balances::from_net(currency, net).map_err(storage)?;
        Ok(Some(balances.with_acquaintances(pairs)))
    }
}

#[cfg(test)]
mod tests;
