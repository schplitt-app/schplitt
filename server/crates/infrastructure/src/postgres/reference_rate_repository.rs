//! `ReferenceRateRepository` adapter: the ECB's reference rates in
//! `PostgreSQL`, table `ecb_rates` (ADR 0003).

use std::collections::BTreeMap;
use std::ops::RangeInclusive;

use application::ports::{ReferenceRateRepository, RepositoryError};
use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{Currency, ReferenceRates, parse_rate};
use sqlx::PgPool;

use super::storage;

pub struct PgReferenceRateRepository {
    pool: PgPool,
}

impl PgReferenceRateRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// The rates of the latest day in [$1, $2] that has all currencies in $3.
const FIND_RATES: &str = "
    SELECT day, currency, per_euro::text FROM ecb_rates
    WHERE currency = ANY($3) AND day = (
        SELECT day FROM ecb_rates
        WHERE currency = ANY($3) AND day BETWEEN $1 AND $2
        GROUP BY day
        HAVING count(*) = cardinality($3)
        ORDER BY day DESC
        LIMIT 1)";

const STORE_RATES: &str = "
    INSERT INTO ecb_rates (currency, day, per_euro)
    SELECT * FROM unnest($1::text[], $2::date[], $3::numeric[])
    ON CONFLICT (currency, day) DO UPDATE
    SET per_euro = EXCLUDED.per_euro, updated_at = now()
    WHERE ecb_rates.per_euro <> EXCLUDED.per_euro";

#[async_trait]
impl ReferenceRateRepository for PgReferenceRateRepository {
    async fn find(
        &self,
        days: RangeInclusive<NaiveDate>,
        currencies: &[Currency],
    ) -> Result<Option<ReferenceRates>, RepositoryError> {
        let codes: Vec<&str> = currencies.iter().map(|currency| currency.code()).collect();
        let rows: Vec<(NaiveDate, String, String)> = sqlx::query_as(FIND_RATES)
            .bind(days.start())
            .bind(days.end())
            .bind(&codes)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        let Some(&(day, _, _)) = rows.first() else {
            return Ok(None);
        };
        let per_euro = rows
            .iter()
            .map(|(_, code, rate)| {
                Ok((
                    Currency::from_code(code).map_err(storage)?,
                    parse_rate(rate).map_err(storage)?,
                ))
            })
            .collect::<Result<Vec<_>, RepositoryError>>()?;
        ReferenceRates::new(day, per_euro)
            .map(Some)
            .map_err(storage)
    }

    async fn store(&self, rates: &[ReferenceRates]) -> Result<u64, RepositoryError> {
        // One row per currency and day: a statement cannot change a row twice.
        let rows: BTreeMap<_, _> = rates
            .iter()
            .flat_map(|day| {
                day.per_euro()
                    .map(move |(currency, rate)| ((currency.code(), day.day()), rate.to_string()))
            })
            .collect();
        if rows.is_empty() {
            return Ok(0);
        }
        let (keys, values): (Vec<_>, Vec<_>) = rows.into_iter().unzip();
        let (codes, days): (Vec<_>, Vec<_>) = keys.into_iter().unzip();
        let result = sqlx::query(STORE_RATES)
            .bind(codes)
            .bind(days)
            .bind(values)
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(result.rows_affected())
    }
}

#[cfg(test)]
mod tests;
