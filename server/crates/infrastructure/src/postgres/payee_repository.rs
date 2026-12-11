//! `PayeeRepository` adapter for `PostgreSQL` (ADR 0011).

use application::ports::{PayeeRepository, RepositoryError};
use async_trait::async_trait;
use domain::{Iban, PayPalMe, PayeeDetails, PayeeError, UserId, WeroContact};
use sqlx::PgPool;

use super::{corrupt, storage};

pub struct PgPayeeRepository {
    pool: PgPool,
}

impl PgPayeeRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// A stored value as the domain checks it now. One a later, stricter
/// check refuses is left out rather than failing the whole profile; the
/// user sees it gone and enters it again.
fn parsed<T>(value: Option<&str>, parse: fn(&str) -> Result<T, PayeeError>) -> Option<T> {
    let value = value?;
    parse(value)
        .inspect_err(|error| {
            tracing::warn!(%error, "a stored payment detail no longer parses");
        })
        .ok()
}

type Row = (
    Option<String>,
    Option<String>,
    Option<String>,
    Option<String>,
);

#[async_trait]
impl PayeeRepository for PgPayeeRepository {
    async fn find(&self, user: UserId) -> Result<PayeeDetails, RepositoryError> {
        let row: Option<Row> = sqlx::query_as(
            "SELECT paypal_me, iban, account_holder, wero FROM payment_details
             WHERE user_id = $1",
        )
        .bind(user.as_uuid())
        .fetch_optional(&self.pool)
        .await
        .map_err(storage)?;
        let Some((paypal_me, iban, holder, wero)) = row else {
            return Ok(PayeeDetails::default());
        };
        let iban = parsed(iban.as_deref(), Iban::parse);
        let holder = iban.as_ref().and(parsed(
            holder.as_deref(),
            PayeeDetails::parse_account_holder,
        ));
        PayeeDetails::new(
            parsed(paypal_me.as_deref(), PayPalMe::parse),
            iban,
            holder,
            parsed(wero.as_deref(), WeroContact::parse),
        )
        .map_err(|_| corrupt("payment details that do not fit together"))
    }

    async fn save(&self, user: UserId, details: &PayeeDetails) -> Result<(), RepositoryError> {
        if details.is_empty() {
            sqlx::query("DELETE FROM payment_details WHERE user_id = $1")
                .bind(user.as_uuid())
                .execute(&self.pool)
                .await
                .map_err(storage)?;
            return Ok(());
        }
        sqlx::query(
            "INSERT INTO payment_details (user_id, paypal_me, iban, account_holder, wero)
             VALUES ($1, $2, $3, $4, $5)
             ON CONFLICT (user_id) DO UPDATE SET paypal_me = $2, iban = $3,
                 account_holder = $4, wero = $5, updated_at = now()",
        )
        .bind(user.as_uuid())
        .bind(details.paypal_me().map(PayPalMe::as_str))
        .bind(details.iban().map(Iban::as_str))
        .bind(details.account_holder().map(domain::Name::as_str))
        .bind(details.wero().map(WeroContact::as_str))
        .execute(&self.pool)
        .await
        .map_err(storage)?;
        Ok(())
    }
}

#[cfg(test)]
mod tests;
