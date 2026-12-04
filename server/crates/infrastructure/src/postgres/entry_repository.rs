//! `EntryRepository` adapter: a group's expenses and payments in one
//! list, filtered in `PostgreSQL` (ADR 0006).

use std::collections::HashMap;

use application::ports::{EntryPage, EntryRepository, Page, PageCursor, RepositoryError};
use async_trait::async_trait;
use chrono::NaiveDate;
use domain::{CategoryId, Entry, EntryFilter, GroupId, MemberId, SearchText};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::{PgExpenseRepository, PgPaymentRepository, corrupt, storage};

pub struct PgEntryRepository {
    pool: PgPool,
}

impl PgEntryRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// The IDs of a page, newest first. Each branch stops after `$10` rows,
/// walking the index on `(group_id, date, id)` backwards from the cursor
/// (`$8`, `$9`); the first page starts after the largest date and ID.
/// `$2` and `$3` bound the period, `$4` asks for expenses without a
/// category and `$5` for one category, both of which leave payments out.
/// `$6` is a member, `$7` the search text, both optional.
const LIST_ENTRIES: &str = "
    (SELECT 'expense' AS kind, e.id, e.spent_on AS day
     FROM expenses e
     WHERE e.group_id = $1 AND e.deleted_at IS NULL
       AND (e.spent_on, e.id) < ($8, $9)
       AND ($2::date IS NULL OR e.spent_on >= $2)
       AND ($3::date IS NULL OR e.spent_on <= $3)
       AND (NOT $4 OR e.category_id IS NULL)
       AND ($5::uuid IS NULL OR e.category_id = $5)
       AND ($6::uuid IS NULL
            OR EXISTS (SELECT 1 FROM expense_payers p
                       WHERE p.group_id = $1 AND p.expense_id = e.id AND p.member_id = $6)
            OR EXISTS (SELECT 1 FROM expense_shares s
                       WHERE s.group_id = $1 AND s.expense_id = e.id AND s.member_id = $6))
       AND ($7::text IS NULL OR strpos(lower(e.title), lower($7)) > 0
            OR strpos(lower(e.note), lower($7)) > 0)
     ORDER BY e.spent_on DESC, e.id DESC
     LIMIT $10)
    UNION ALL
    (SELECT 'payment' AS kind, t.id, t.settled_on AS day
     FROM settlements t
     WHERE t.group_id = $1 AND t.deleted_at IS NULL
       AND NOT $4 AND $5::uuid IS NULL
       AND (t.settled_on, t.id) < ($8, $9)
       AND ($2::date IS NULL OR t.settled_on >= $2)
       AND ($3::date IS NULL OR t.settled_on <= $3)
       AND ($6::uuid IS NULL OR t.from_member_id = $6 OR t.to_member_id = $6)
       AND ($7::text IS NULL OR strpos(lower(t.note), lower($7)) > 0)
     ORDER BY t.settled_on DESC, t.id DESC
     LIMIT $10)
    ORDER BY day DESC, id DESC
    LIMIT $10";

#[derive(sqlx::FromRow)]
struct EntryRow {
    kind: String,
    id: Uuid,
}

#[async_trait]
impl EntryRepository for PgEntryRepository {
    async fn list(
        &self,
        group: GroupId,
        filter: &EntryFilter,
        after: Option<PageCursor<Uuid>>,
        limit: usize,
    ) -> Result<EntryPage, RepositoryError> {
        // One more than asked tells whether there is another page.
        let fetch = i64::try_from(limit).map_err(storage)?.saturating_add(1);
        let (date, id) = after.map_or((NaiveDate::MAX, Uuid::max()), |after| {
            (after.date, after.id)
        });
        let (uncategorized, category) = filter.category_parts();
        // IDs and entries from the same snapshot.
        let mut transaction = self
            .pool
            .begin_with("BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
            .await
            .map_err(storage)?;
        let rows = sqlx::query_as::<_, EntryRow>(LIST_ENTRIES)
            .bind(group.as_uuid())
            .bind(filter.period.start())
            .bind(filter.period.end())
            .bind(uncategorized)
            .bind(category.map(CategoryId::as_uuid))
            .bind(filter.member.map(MemberId::as_uuid))
            .bind(filter.text.as_ref().map(SearchText::as_str))
            .bind(date)
            .bind(id)
            .bind(fetch)
            .fetch_all(&mut *transaction)
            .await
            .map_err(storage)?;
        let ids_of = |kind: &str| -> Vec<Uuid> {
            rows.iter()
                .filter(|row| row.kind == kind)
                .map(|row| row.id)
                .collect()
        };
        let mut entries: HashMap<Uuid, Entry> = HashMap::new();
        // A page of one kind, as with a category, reads only that kind.
        let expense_ids = ids_of("expense");
        if !expense_ids.is_empty() {
            for expense in
                PgExpenseRepository::by_ids(&mut transaction, group, &expense_ids).await?
            {
                entries.insert(expense.id.as_uuid(), Entry::Expense(expense));
            }
        }
        let payment_ids = ids_of("payment");
        if !payment_ids.is_empty() {
            for payment in
                PgPaymentRepository::by_ids(&mut transaction, group, &payment_ids).await?
            {
                entries.insert(payment.id.as_uuid(), Entry::Payment(payment));
            }
        }
        transaction.commit().await.map_err(storage)?;
        let ordered = rows
            .iter()
            .map(|row| {
                entries
                    .remove(&row.id)
                    .ok_or_else(|| corrupt("entry missing from its own snapshot"))
            })
            .collect::<Result<Vec<_>, _>>()?;
        Ok(Page::of_fetched(ordered, limit, |entry| {
            PageCursor::from(entry)
        }))
    }
}

#[cfg(test)]
mod tests;
