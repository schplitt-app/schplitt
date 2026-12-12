//! `ExpenseRepository` adapter: expenses with their payers and shares
//! in `PostgreSQL` (ADR 0005).

use std::collections::HashMap;

use application::ports::{
    ExpensePage, ExpenseRepository, Page, PageCursor, RepositoryError, WriteError,
};
use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{
    CategoryId, Currency, Expense, ExpenseAmounts, ExpenseDetails, ExpenseId, ExpenseShare,
    ExpenseTitle, GroupId, MemberId, Money, Note, Payers, Split, SplitMethod, UserId,
};
use sqlx::error::ErrorKind;
use sqlx::types::Uuid;
use sqlx::{PgPool, Postgres, Transaction};

use super::sync_repository::{ChangeWindow, Slice};
use super::{corrupt, is_id_taken, lock_group, mark_agent, missed, rate, rate_source, storage};

pub struct PgExpenseRepository {
    pool: PgPool,
}

impl PgExpenseRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// An expense's category must exist; the trigger `check_expense_category`
/// raises a foreign key violation without a constraint name when it is
/// deleted or belongs to another group.
const CATEGORY_KEY: &str = "expenses_category_id_fkey";

/// The creator shows as their member in the group, also after they left.
/// Amounts in the base currency are in the group's.
macro_rules! select_expenses {
    ($($condition:literal),*) => {
        concat!(
            "SELECT e.id, e.title, e.category_id, e.spent_on, e.amount, e.currency,
                    e.exchange_rate::text AS exchange_rate, e.rate_source, e.base_amount,
                    g.base_currency, e.split_method, e.note, m.id AS created_by,
                    e.version,
                    (SELECT count(*) FROM receipts r
                     WHERE r.group_id = e.group_id AND r.expense_id = e.id
                       AND r.deleted_at IS NULL) AS receipts
             FROM expenses e
             JOIN groups g ON g.id = e.group_id
             LEFT JOIN group_members m ON m.group_id = e.group_id AND m.user_id = e.created_by
             WHERE e.group_id = $1 AND e.deleted_at IS NULL",
            $(" AND ", $condition,)*
        )
    };
}

const FIRST_PAGE: &str = concat!(
    select_expenses!(),
    " ORDER BY e.spent_on DESC, e.id DESC LIMIT $2"
);

const NEXT_PAGE: &str = concat!(
    select_expenses!("(e.spent_on, e.id) < ($3, $4)"),
    " ORDER BY e.spent_on DESC, e.id DESC LIMIT $2"
);

const FIND_EXPENSE: &str = select_expenses!("e.id = $2");

/// Those after `$2` by ID, up to `$3` of them (`NULL`: all).
const ALL_EXPENSES: &str = concat!(
    select_expenses!("($2::uuid IS NULL OR e.id > $2)"),
    " ORDER BY e.id LIMIT $3"
);

const EXPENSES_BY_ID: &str = select_expenses!("e.id = ANY($2)");

/// Expenses that changed in the transactions from `$2` up to `$3`, not
/// including it (see `PgSyncRepository`).
const CHANGED_EXPENSES: &str = concat!(
    select_expenses!(
        "e.id IN (SELECT entity_id FROM change_log
                  WHERE group_id = $1 AND entity = 'expense'
                    AND tx >= $2::text::xid8 AND tx < $3::text::xid8)"
    ),
    " ORDER BY e.id"
);

const DELETED_EXPENSES: &str = "
    SELECT id FROM expenses
    WHERE group_id = $1 AND deleted_at IS NOT NULL
      AND id IN (SELECT entity_id FROM change_log
                 WHERE group_id = $1 AND entity = 'expense'
                   AND tx >= $2::text::xid8 AND tx < $3::text::xid8)
    ORDER BY id";

const SELECT_PAYERS: &str = "
    SELECT expense_id, member_id, amount, base_amount
    FROM expense_payers
    WHERE group_id = $1 AND expense_id = ANY($2)
    ORDER BY expense_id, member_id";

const SELECT_SHARES: &str = "
    SELECT expense_id, member_id, input_value, amount, base_amount
    FROM expense_shares
    WHERE group_id = $1 AND expense_id = ANY($2)
    ORDER BY expense_id, member_id";

/// The members the expense names that are current, or were already in
/// the expense `$3` (none when adding one). The share lock makes removing
/// one of them wait until the expense is saved; a removal that came first
/// shows here. Members are locked before the group, in the same order as
/// removing an owner, which locks the member and then the group.
const LOCK_MEMBERS: &str = "
    SELECT count(*) FROM (
        SELECT 1 FROM group_members m
        WHERE m.group_id = $1 AND m.id = ANY($2) AND (
            m.deleted_at IS NULL
            OR EXISTS (
                SELECT 1 FROM expense_payers p
                WHERE p.group_id = $1 AND p.expense_id = $3 AND p.member_id = m.id)
            OR EXISTS (
                SELECT 1 FROM expense_shares s
                WHERE s.group_id = $1 AND s.expense_id = $3 AND s.member_id = m.id))
        FOR SHARE OF m
    ) AS available";

const INSERT_EXPENSE: &str = "
    INSERT INTO expenses (id, group_id, title, category_id, spent_on, amount, currency,
                          exchange_rate, rate_source, base_amount, split_method, note,
                          created_by, updated_by)
    VALUES (coalesce($13, uuidv7()), $1, $2, $3, $4, $5, $6, $7::numeric, $8, $9, $10, $11,
            $12, $12)
    RETURNING id";

const UPDATE_EXPENSE: &str = "
    UPDATE expenses
    SET title = $4, category_id = $5, spent_on = $6, amount = $7, currency = $8,
        exchange_rate = $9::numeric, rate_source = $10, base_amount = $11,
        split_method = $12, note = $13, version = version + 1, updated_at = now(),
        updated_by = $14
    WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
    RETURNING id";

const DELETE_PAYERS: &str = "DELETE FROM expense_payers WHERE group_id = $1 AND expense_id = $2";

const INSERT_PAYERS: &str = "
    INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
    SELECT $1, $2, * FROM UNNEST($3::uuid[], $4::bigint[], $5::bigint[])";

const DELETE_SHARES: &str = "DELETE FROM expense_shares WHERE group_id = $1 AND expense_id = $2";

const INSERT_SHARES: &str = "
    INSERT INTO expense_shares (group_id, expense_id, member_id, input_value, amount, base_amount)
    SELECT $1, $2, * FROM UNNEST($3::uuid[], $4::bigint[], $5::bigint[], $6::bigint[])";

const DELETE_EXPENSE: &str = "
    UPDATE expenses
    SET deleted_at = now(), version = version + 1, updated_at = now(), updated_by = $4
    WHERE group_id = $1 AND id = $2 AND version = $3 AND deleted_at IS NULL
      AND EXISTS (SELECT 1 FROM groups WHERE id = $1 AND deleted_at IS NULL)";

const EXPENSE_VERSION: &str = "
    SELECT e.version FROM expenses e JOIN groups g ON g.id = e.group_id
    WHERE e.group_id = $1 AND e.id = $2 AND e.deleted_at IS NULL AND g.deleted_at IS NULL";

#[derive(sqlx::FromRow)]
struct ExpenseRow {
    id: Uuid,
    title: String,
    category_id: Option<Uuid>,
    spent_on: NaiveDate,
    amount: i64,
    currency: String,
    exchange_rate: Option<String>,
    rate_source: Option<String>,
    base_amount: i64,
    base_currency: String,
    split_method: String,
    note: Option<String>,
    created_by: Option<Uuid>,
    version: i64,
    receipts: i64,
}

#[derive(sqlx::FromRow)]
struct PayerRow {
    expense_id: Uuid,
    member_id: Uuid,
    amount: i64,
    base_amount: i64,
}

#[derive(sqlx::FromRow)]
struct ShareRow {
    expense_id: Uuid,
    member_id: Uuid,
    input_value: Option<i64>,
    amount: i64,
    base_amount: i64,
}

fn currency(code: &str) -> Result<Currency, RepositoryError> {
    Currency::from_code(code).map_err(storage)
}

/// The split as entered, from the method and the shares' input values.
fn split(method: &str, shares: &[ShareRow]) -> Result<Split, RepositoryError> {
    let method = match method {
        "equal" => SplitMethod::Equal,
        "shares" => SplitMethod::Shares,
        "percent" => SplitMethod::Percent,
        "exact" => SplitMethod::Exact,
        _ => return Err(corrupt("unknown split method")),
    };
    let values = shares
        .iter()
        .map(|share| (MemberId::from_uuid(share.member_id), share.input_value));
    Split::from_values(method, values).map_err(storage)
}

fn expense(
    row: ExpenseRow,
    payers: &[PayerRow],
    shares: &[ShareRow],
) -> Result<Expense, RepositoryError> {
    let currency_of_expense = currency(&row.currency)?;
    let base_currency = currency(&row.base_currency)?;
    let note = match row.note {
        Some(note) => Note::parse(&note).map_err(storage)?,
        None => None,
    };
    Ok(Expense {
        id: ExpenseId::from_uuid(row.id),
        details: ExpenseDetails {
            title: ExpenseTitle::parse(&row.title).map_err(storage)?,
            category: row.category_id.map(CategoryId::from_uuid),
            spent_on: row.spent_on,
            amount: Money::new(row.amount, currency_of_expense),
            rate: rate(row.exchange_rate, row.rate_source)?,
            payers: Payers::new(
                payers
                    .iter()
                    .map(|payer| (MemberId::from_uuid(payer.member_id), payer.amount)),
            )
            .map_err(storage)?,
            split: split(&row.split_method, shares)?,
            note,
        },
        amounts: ExpenseAmounts {
            base_amount: Money::new(row.base_amount, base_currency),
            payers: payers
                .iter()
                .map(|payer| ExpenseShare {
                    member: MemberId::from_uuid(payer.member_id),
                    amount: Money::new(payer.amount, currency_of_expense),
                    base_amount: Money::new(payer.base_amount, base_currency),
                })
                .collect(),
            shares: shares
                .iter()
                .map(|share| ExpenseShare {
                    member: MemberId::from_uuid(share.member_id),
                    amount: Money::new(share.amount, currency_of_expense),
                    base_amount: Money::new(share.base_amount, base_currency),
                })
                .collect(),
        },
        created_by: row.created_by.map(MemberId::from_uuid),
        version: row.version,
        receipts: usize::try_from(row.receipts).map_err(storage)?,
    })
}

const fn method(split: &Split) -> &'static str {
    match split.method() {
        SplitMethod::Equal => "equal",
        SplitMethod::Shares => "shares",
        SplitMethod::Percent => "percent",
        SplitMethod::Exact => "exact",
    }
}

/// Turns the category check's violation into
/// [`WriteError::CategoryUnavailable`], and a taken ID into
/// [`WriteError::IdTaken`].
fn write_error(error: sqlx::Error) -> WriteError {
    if is_id_taken(&error, "expenses_pkey") {
        return WriteError::IdTaken;
    }
    if let sqlx::Error::Database(database) = &error
        && database.kind() == ErrorKind::ForeignKeyViolation
        && matches!(database.constraint(), None | Some(CATEGORY_KEY))
    {
        return WriteError::CategoryUnavailable;
    }
    WriteError::Storage(storage(error))
}

impl PgExpenseRepository {
    /// The expenses of the rows, with their payers and shares.
    async fn with_parts(
        transaction: &mut Transaction<'_, Postgres>,
        group: GroupId,
        rows: Vec<ExpenseRow>,
    ) -> Result<Vec<Expense>, RepositoryError> {
        let ids: Vec<Uuid> = rows.iter().map(|row| row.id).collect();
        let mut payers: HashMap<Uuid, Vec<PayerRow>> = HashMap::new();
        for payer in sqlx::query_as::<_, PayerRow>(SELECT_PAYERS)
            .bind(group.as_uuid())
            .bind(&ids)
            .fetch_all(&mut **transaction)
            .await
            .map_err(storage)?
        {
            payers.entry(payer.expense_id).or_default().push(payer);
        }
        let mut shares: HashMap<Uuid, Vec<ShareRow>> = HashMap::new();
        for share in sqlx::query_as::<_, ShareRow>(SELECT_SHARES)
            .bind(group.as_uuid())
            .bind(&ids)
            .fetch_all(&mut **transaction)
            .await
            .map_err(storage)?
        {
            shares.entry(share.expense_id).or_default().push(share);
        }
        rows.into_iter()
            .map(|row| {
                let paid = payers.remove(&row.id).unwrap_or_default();
                let owed = shares.remove(&row.id).unwrap_or_default();
                expense(row, &paid, &owed)
            })
            .collect()
    }

    async fn find_in(
        transaction: &mut Transaction<'_, Postgres>,
        group: GroupId,
        id: ExpenseId,
    ) -> Result<Option<Expense>, RepositoryError> {
        let row = sqlx::query_as::<_, ExpenseRow>(FIND_EXPENSE)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&mut **transaction)
            .await
            .map_err(storage)?;
        let Some(row) = row else {
            return Ok(None);
        };
        Ok(Self::with_parts(transaction, group, vec![row]).await?.pop())
    }

    /// The expenses with these IDs that are not deleted, in no order.
    pub(super) async fn by_ids(
        transaction: &mut Transaction<'_, Postgres>,
        group: GroupId,
        ids: &[Uuid],
    ) -> Result<Vec<Expense>, RepositoryError> {
        let rows = sqlx::query_as::<_, ExpenseRow>(EXPENSES_BY_ID)
            .bind(group.as_uuid())
            .bind(ids)
            .fetch_all(&mut **transaction)
            .await
            .map_err(storage)?;
        Self::with_parts(transaction, group, rows).await
    }

    /// The expenses that changed in `window` and are not deleted, and the
    /// IDs of those that are; without a window, every expense that is not
    /// deleted.
    pub(super) async fn changes_in(
        transaction: &mut Transaction<'_, Postgres>,
        group: GroupId,
        window: Option<&ChangeWindow>,
        slice: &Slice,
    ) -> Result<(Vec<Expense>, Vec<ExpenseId>), RepositoryError> {
        let Some(window) = window else {
            if slice.none {
                return Ok((Vec::new(), Vec::new()));
            }
            let rows = sqlx::query_as::<_, ExpenseRow>(ALL_EXPENSES)
                .bind(group.as_uuid())
                .bind(slice.after)
                .bind(slice.limit)
                .fetch_all(&mut **transaction)
                .await
                .map_err(storage)?;
            return Ok((
                Self::with_parts(transaction, group, rows).await?,
                Vec::new(),
            ));
        };
        let rows = sqlx::query_as::<_, ExpenseRow>(CHANGED_EXPENSES)
            .bind(group.as_uuid())
            .bind(window.since())
            .bind(window.until())
            .fetch_all(&mut **transaction)
            .await
            .map_err(storage)?;
        let changed = Self::with_parts(transaction, group, rows).await?;
        let deleted = sqlx::query_scalar(DELETED_EXPENSES)
            .bind(group.as_uuid())
            .bind(window.since())
            .bind(window.until())
            .fetch_all(&mut **transaction)
            .await
            .map_err(storage)?
            .into_iter()
            .map(ExpenseId::from_uuid)
            .collect();
        Ok((changed, deleted))
    }

    /// Takes share locks on the expense's members and checks that they
    /// are current or, when `existing` is given, were in it before.
    async fn lock_members(
        transaction: &mut Transaction<'_, Postgres>,
        group: GroupId,
        details: &ExpenseDetails,
        existing: Option<ExpenseId>,
    ) -> Result<(), WriteError> {
        let members: Vec<Uuid> = details.members().iter().map(|m| m.as_uuid()).collect();
        let available: i64 = sqlx::query_scalar(LOCK_MEMBERS)
            .bind(group.as_uuid())
            .bind(&members)
            .bind(existing.map(ExpenseId::as_uuid))
            .fetch_one(&mut **transaction)
            .await
            .map_err(storage)?;
        if usize::try_from(available).ok() == Some(members.len()) {
            Ok(())
        } else {
            Err(WriteError::MemberRemoved)
        }
    }

    /// Writes the payers and the shares of a new or emptied expense.
    async fn insert_shares(
        transaction: &mut Transaction<'_, Postgres>,
        group: GroupId,
        id: Uuid,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
    ) -> Result<(), WriteError> {
        let payers = &amounts.payers;
        sqlx::query(INSERT_PAYERS)
            .bind(group.as_uuid())
            .bind(id)
            .bind(
                payers
                    .iter()
                    .map(|p| p.member.as_uuid())
                    .collect::<Vec<_>>(),
            )
            .bind(payers.iter().map(|p| p.amount.minor()).collect::<Vec<_>>())
            .bind(
                payers
                    .iter()
                    .map(|p| p.base_amount.minor())
                    .collect::<Vec<_>>(),
            )
            .execute(&mut **transaction)
            .await
            .map_err(write_error)?;

        let inputs: HashMap<MemberId, Option<i64>> = details.split.values().into_iter().collect();
        let shares = &amounts.shares;
        let members: Vec<Uuid> = shares.iter().map(|s| s.member.as_uuid()).collect();
        let values: Vec<Option<i64>> = shares
            .iter()
            .map(|s| inputs.get(&s.member).copied().flatten())
            .collect();
        let minors: Vec<i64> = shares.iter().map(|s| s.amount.minor()).collect();
        let base_minors: Vec<i64> = shares.iter().map(|s| s.base_amount.minor()).collect();
        sqlx::query(INSERT_SHARES)
            .bind(group.as_uuid())
            .bind(id)
            .bind(members)
            .bind(values)
            .bind(minors)
            .bind(base_minors)
            .execute(&mut **transaction)
            .await
            .map_err(write_error)?;
        Ok(())
    }

    /// Reads the expense just written and commits.
    async fn finish(
        mut transaction: Transaction<'_, Postgres>,
        group: GroupId,
        id: Uuid,
    ) -> Result<Expense, WriteError> {
        let written = Self::find_in(&mut transaction, group, ExpenseId::from_uuid(id))
            .await?
            .ok_or_else(|| corrupt("expense missing after writing it"))?;
        transaction.commit().await.map_err(storage)?;
        Ok(written)
    }

    /// Why a write that named `version` found no expense.
    async fn missed(&self, group: GroupId, id: ExpenseId, version: i64) -> WriteError {
        let current = sqlx::query_scalar(EXPENSE_VERSION)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .fetch_optional(&self.pool)
            .await;
        match current {
            Ok(current) => missed(current, version, WriteError::VersionConflict),
            Err(error) => WriteError::Storage(storage(error)),
        }
    }
}

#[async_trait]
impl ExpenseRepository for PgExpenseRepository {
    async fn list(
        &self,
        group: GroupId,
        after: Option<PageCursor<ExpenseId>>,
        limit: usize,
    ) -> Result<ExpensePage, RepositoryError> {
        // One more than asked tells whether there is another page.
        let fetch = i64::try_from(limit).map_err(storage)?.saturating_add(1);
        let mut transaction = self
            .pool
            .begin_with("BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
            .await
            .map_err(storage)?;
        let query = match after {
            None => sqlx::query_as::<_, ExpenseRow>(FIRST_PAGE)
                .bind(group.as_uuid())
                .bind(fetch),
            Some(after) => sqlx::query_as::<_, ExpenseRow>(NEXT_PAGE)
                .bind(group.as_uuid())
                .bind(fetch)
                .bind(after.date)
                .bind(after.id.as_uuid()),
        };
        let rows = query.fetch_all(&mut *transaction).await.map_err(storage)?;
        // Payers and shares only for the expenses on this page.
        let page = Page::of_fetched(rows, limit, |row| PageCursor {
            date: row.spent_on,
            id: ExpenseId::from_uuid(row.id),
        });
        let expenses = Self::with_parts(&mut transaction, group, page.items).await?;
        transaction.commit().await.map_err(storage)?;
        Ok(ExpensePage {
            items: expenses,
            next: page.next,
        })
    }

    async fn find(
        &self,
        group: GroupId,
        id: ExpenseId,
    ) -> Result<Option<Expense>, RepositoryError> {
        // Expense, payers and shares from the same snapshot.
        let mut transaction = self
            .pool
            .begin_with("BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
            .await
            .map_err(storage)?;
        let found = Self::find_in(&mut transaction, group, id).await?;
        transaction.commit().await.map_err(storage)?;
        Ok(found)
    }

    async fn add(
        &self,
        group: GroupId,
        id: Option<ExpenseId>,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        by: UserId,
    ) -> Result<Expense, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        Self::lock_members(&mut transaction, group, details, None).await?;
        lock_group(&mut transaction, group, amounts.base_amount.currency()).await?;
        mark_agent(&mut transaction).await?;
        let id: Uuid = sqlx::query_scalar(INSERT_EXPENSE)
            .bind(group.as_uuid())
            .bind(details.title.as_str())
            .bind(details.category.map(CategoryId::as_uuid))
            .bind(details.spent_on)
            .bind(details.amount.minor())
            .bind(details.amount.currency().code())
            .bind(details.rate.map(|rate| rate.value.to_string()))
            .bind(details.rate.map(|rate| rate_source(rate.source)))
            .bind(amounts.base_amount.minor())
            .bind(method(&details.split))
            .bind(details.note.as_ref().map(Note::as_str))
            .bind(by.as_uuid())
            .bind(id.map(ExpenseId::as_uuid))
            .fetch_one(&mut *transaction)
            .await
            .map_err(write_error)?;
        Self::insert_shares(&mut transaction, group, id, details, amounts).await?;
        Self::finish(transaction, group, id).await
    }

    async fn update(
        &self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        details: &ExpenseDetails,
        amounts: &ExpenseAmounts,
        by: UserId,
    ) -> Result<Expense, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        Self::lock_members(&mut transaction, group, details, Some(id)).await?;
        lock_group(&mut transaction, group, amounts.base_amount.currency()).await?;
        mark_agent(&mut transaction).await?;
        let updated: Option<Uuid> = sqlx::query_scalar(UPDATE_EXPENSE)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(details.title.as_str())
            .bind(details.category.map(CategoryId::as_uuid))
            .bind(details.spent_on)
            .bind(details.amount.minor())
            .bind(details.amount.currency().code())
            .bind(details.rate.map(|rate| rate.value.to_string()))
            .bind(details.rate.map(|rate| rate_source(rate.source)))
            .bind(amounts.base_amount.minor())
            .bind(method(&details.split))
            .bind(details.note.as_ref().map(Note::as_str))
            .bind(by.as_uuid())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(write_error)?;
        if updated.is_none() {
            drop(transaction);
            return Err(self.missed(group, id, version).await);
        }
        for delete in [DELETE_PAYERS, DELETE_SHARES] {
            sqlx::query(delete)
                .bind(group.as_uuid())
                .bind(id.as_uuid())
                .execute(&mut *transaction)
                .await
                .map_err(storage)?;
        }
        Self::insert_shares(&mut transaction, group, id.as_uuid(), details, amounts).await?;
        Self::finish(transaction, group, id.as_uuid()).await
    }

    async fn delete(
        &self,
        group: GroupId,
        id: ExpenseId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError> {
        let deleted = sqlx::query(DELETE_EXPENSE)
            .bind(group.as_uuid())
            .bind(id.as_uuid())
            .bind(version)
            .bind(by.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?
            .rows_affected();
        if deleted == 1 {
            Ok(())
        } else {
            Err(self.missed(group, id, version).await)
        }
    }
}

#[cfg(test)]
mod tests;
