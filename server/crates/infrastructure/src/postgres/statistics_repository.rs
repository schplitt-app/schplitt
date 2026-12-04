//! `StatisticsRepository` adapter: sums of expenses added up by
//! `PostgreSQL` (ADR 0006).

use application::ports::{RepositoryError, StatisticsRepository};
use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{
    CategoryFilter, CategoryId, Currency, GroupId, MemberId, Statistics, StatisticsFilter,
};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::storage;

pub struct PgStatisticsRepository {
    pool: PgPool,
}

impl PgStatisticsRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// The expenses that count are those not deleted in the period ($2 to
/// $3, open if NULL) and category ($4: only those without one; $5: only
/// this one). The shares that count are all of them, or only those of the
/// member $6; so are the expenses paid. Each row is either a month and
/// category with a sum, or a member with what they paid and their share,
/// all in the base currency. The base currency comes from the same
/// statement and so from the same snapshot as the sums; a group without
/// any gives one row with neither. The amounts are limited (ADR 0005), so
/// the sums fit `bigint`.
const STATISTICS: &str = "
    WITH counted AS (
        SELECT id, category_id, spent_on FROM expenses
        WHERE group_id = $1 AND deleted_at IS NULL
          AND ($2::date IS NULL OR spent_on >= $2)
          AND ($3::date IS NULL OR spent_on <= $3)
          AND (NOT $4 OR category_id IS NULL)
          AND ($5::uuid IS NULL OR category_id = $5)
    ), shares AS (
        SELECT c.spent_on, c.category_id, s.member_id, s.base_amount
        FROM counted c JOIN expense_shares s ON s.expense_id = c.id
        WHERE s.group_id = $1 AND ($6::uuid IS NULL OR s.member_id = $6)
    ), spending AS (
        SELECT date_trunc('month', spent_on::timestamp)::date AS month, category_id,
               sum(base_amount)::bigint AS amount
        FROM shares
        GROUP BY 1, 2
    ), members AS (
        SELECT member_id, sum(paid)::bigint AS paid, sum(share)::bigint AS share
        FROM (
            SELECT p.member_id, p.base_amount, 0
            FROM counted c JOIN expense_payers p ON p.expense_id = c.id
            WHERE p.group_id = $1 AND ($6::uuid IS NULL OR p.member_id = $6)
            UNION ALL
            SELECT member_id, 0, base_amount FROM shares
        ) AS m (member_id, paid, share)
        GROUP BY member_id
    ), sums AS (
        SELECT month, category_id, NULL::uuid AS member_id, NULL::bigint AS paid, amount
        FROM spending
        UNION ALL
        SELECT NULL, NULL, member_id, paid, share FROM members
    )
    SELECT g.base_currency, sums.month, sums.category_id, sums.member_id, sums.paid, sums.amount
    FROM groups g LEFT JOIN sums ON true
    WHERE g.id = $1 AND g.deleted_at IS NULL";

type Row = (
    String,
    Option<NaiveDate>,
    Option<Uuid>,
    Option<Uuid>,
    Option<i64>,
    Option<i64>,
);

#[async_trait]
impl StatisticsRepository for PgStatisticsRepository {
    async fn statistics(
        &self,
        group: GroupId,
        filter: &StatisticsFilter,
    ) -> Result<Option<Statistics>, RepositoryError> {
        let (uncategorized, category) = match filter.category {
            CategoryFilter::All => (false, None),
            CategoryFilter::Uncategorized => (true, None),
            CategoryFilter::Only(category) => (false, Some(category.as_uuid())),
        };
        let rows: Vec<Row> = sqlx::query_as(STATISTICS)
            .bind(group.as_uuid())
            .bind(filter.period.start())
            .bind(filter.period.end())
            .bind(uncategorized)
            .bind(category)
            .bind(filter.member.map(MemberId::as_uuid))
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        let Some((code, ..)) = rows.first() else {
            return Ok(None);
        };
        let currency = Currency::from_code(code).map_err(storage)?;
        let spending = rows
            .iter()
            .filter_map(|(_, month, category, _, _, amount)| {
                Some(((*month)?, category.map(CategoryId::from_uuid), (*amount)?))
            });
        let members = rows.iter().filter_map(|(_, _, _, member, paid, share)| {
            Some((MemberId::from_uuid((*member)?), (*paid)?, (*share)?))
        });
        Statistics::from_sums(currency, spending, members)
            .map(Some)
            .map_err(storage)
    }
}

#[cfg(test)]
mod tests;
