//! `PostgreSQL`: connection pool, migrations and the repository adapters.

pub mod account_repository;
pub mod activity_repository;
pub mod agent_repository;
pub mod balance_repository;
pub mod category_repository;
pub mod change_feed;
pub mod device_repository;
pub mod entry_repository;
pub mod expense_repository;
pub mod group_repository;
pub mod invite_repository;
pub mod muted_group_repository;
pub mod payee_repository;
pub mod payment_repository;
pub mod pool;
pub mod processed_mutation_repository;
pub mod receipt_repository;
pub mod reference_rate_repository;
pub mod reminder_repository;
pub mod session_repository;
pub mod statistics_repository;
pub mod sync_repository;
#[cfg(test)]
mod testing;
pub mod user_repository;
pub mod vapid_key_repository;

pub use account_repository::PgAccountRepository;
pub use activity_repository::PgActivityRepository;
pub use agent_repository::PgAgentRepository;
pub use balance_repository::PgBalanceRepository;
pub use category_repository::PgCategoryRepository;
pub use change_feed::PgChangeFeed;
pub use device_repository::PgDeviceRepository;
pub use entry_repository::PgEntryRepository;
pub use expense_repository::PgExpenseRepository;
pub use group_repository::PgGroupRepository;
pub use invite_repository::PgInviteRepository;
pub use muted_group_repository::PgMutedGroupRepository;
pub use payee_repository::PgPayeeRepository;
pub use payment_repository::PgPaymentRepository;
pub use pool::{DatabaseError, MIGRATOR, connect, connect_and_migrate};
pub use processed_mutation_repository::PgProcessedMutationRepository;
pub use receipt_repository::PgReceiptRepository;
pub use reference_rate_repository::PgReferenceRateRepository;
pub use reminder_repository::PgReminderRepository;
pub use session_repository::PgSessionRepository;
pub use statistics_repository::PgStatisticsRepository;
pub use sync_repository::PgSyncRepository;
pub use user_repository::PgUserRepository;
pub use vapid_key_repository::PgVapidKeyRepository;

use application::ports::{RepositoryError, WriteError};
use domain::{ActingAgent, Currency, GroupId, RateSnapshot, RateSource, parse_rate};
use sqlx::{Postgres, Transaction};

/// Wraps a database error, or a stored value the domain rejects (only
/// possible if the database was changed by hand), for the ports.
fn storage(error: impl std::error::Error + Send + Sync + 'static) -> RepositoryError {
    RepositoryError(Box::new(error))
}

/// A stored row the domain cannot make sense of.
fn corrupt(message: &str) -> RepositoryError {
    RepositoryError(message.to_owned().into())
}

/// Whether the error is a violation of the primary key `key`: a client
/// chose an ID that is taken.
fn is_id_taken(error: &sqlx::Error, key: &str) -> bool {
    matches!(error, sqlx::Error::Database(database) if database.constraint() == Some(key))
}

/// Why a write that named `version` found no row: the row is gone, or the
/// version is outdated.
fn missed(current: Option<i64>, version: i64, otherwise: WriteError) -> WriteError {
    match current {
        None => WriteError::NotFound,
        Some(current) if current != version => WriteError::VersionConflict,
        Some(_) => otherwise,
    }
}

/// Writes of expenses and payments wait for a base currency change, or
/// make it wait until they commit; it then sees their entry and refuses
/// (see `PgGroupRepository`).
const LOCK_GROUP: &str = "
    SELECT base_currency FROM groups WHERE id = $1 AND deleted_at IS NULL FOR SHARE";

/// Takes a share lock on the group and checks that its base currency is
/// still `base`, the one the amounts were converted to.
async fn lock_group(
    transaction: &mut Transaction<'_, Postgres>,
    group: GroupId,
    base: Currency,
) -> Result<(), WriteError> {
    let current: Option<String> = sqlx::query_scalar(LOCK_GROUP)
        .bind(group.as_uuid())
        .fetch_optional(&mut **transaction)
        .await
        .map_err(storage)?;
    match current {
        None => Err(WriteError::NotFound),
        Some(current) if current != base.code() => Err(WriteError::BaseCurrencyChanged),
        Some(_) => Ok(()),
    }
}

/// Hands the agent the request acts through (`application::acting`) to
/// the transaction, for the activity log to mark the change with.
const MARK_AGENT: &str = "
    SELECT set_config('schplitt.agent', $1, true), set_config('schplitt.agent_name', $2, true)";

/// Marks the transaction's changes with the acting agent, if there is one.
async fn mark_agent(transaction: &mut Transaction<'_, Postgres>) -> Result<(), WriteError> {
    let (kind, name) = match application::acting::current() {
        None => return Ok(()),
        Some(ActingAgent::App { name }) => ("app", name),
        Some(ActingAgent::Key) => ("key", String::new()),
    };
    sqlx::query(MARK_AGENT)
        .bind(kind)
        .bind(name)
        .execute(&mut **transaction)
        .await
        .map_err(storage)?;
    Ok(())
}

/// An entry's stored rate and its source, if it has one.
fn rate(
    value: Option<String>,
    source: Option<String>,
) -> Result<Option<RateSnapshot>, RepositoryError> {
    let (Some(value), Some(source)) = (value, source) else {
        return Ok(None);
    };
    let source = match source.as_str() {
        "ecb" => RateSource::Ecb,
        "manual" => RateSource::Manual,
        _ => return Err(RepositoryError("unknown rate source".into())),
    };
    Ok(Some(RateSnapshot {
        value: parse_rate(&value).map_err(storage)?,
        source,
    }))
}

/// How `rate_source` stores a [`RateSource`].
const fn rate_source(source: RateSource) -> &'static str {
    match source {
        RateSource::Ecb => "ecb",
        RateSource::Manual => "manual",
    }
}
