//! `SyncRepository` adapter: a group as it is now, with the expenses and
//! payments `change_log` names since a client's last pull (ADR 0007).
//!
//! The cursor is the oldest transaction still running when a pull reads,
//! `pg_snapshot_xmin`. Every transaction before it has ended, so the
//! next pull, which reads the log from there, misses no change. Changes of
//! transactions from it on that already committed come again next time;
//! clients apply a pull idempotently. A cursor beyond the current
//! transactions cannot come from this database's history and gets a
//! complete pull.

use application::ports::{
    GroupChanges, PageMark, PullPage, RepositoryError, SyncCursor, SyncRepository,
};
use async_trait::async_trait;
use domain::{ExpenseId, GroupId, PaymentId, ReceiptId};
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::storage;
use super::{
    PgCategoryRepository, PgExpenseRepository, PgGroupRepository, PgPaymentRepository,
    PgReceiptRepository,
};

pub struct PgSyncRepository {
    pool: PgPool,
}

impl PgSyncRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// As the first statement, it fixes the snapshot the whole pull reads.
const OLDEST_RUNNING: &str = "SELECT pg_snapshot_xmin(pg_current_snapshot())::text";

/// The transactions whose changes a pull names: from `since` up to
/// `until`, not including it. Both are `xid8` values as text.
pub(super) struct ChangeWindow {
    since: String,
    until: String,
}

/// Which of all objects of a kind a complete pull reads: those after an
/// ID, by ID, up to a number; by default all.
#[derive(Default)]
pub(super) struct Slice {
    pub(super) after: Option<Uuid>,
    /// `None` reads all; `LIMIT NULL` means no limit.
    pub(super) limit: Option<i64>,
    /// The kind is done: read nothing.
    pub(super) none: bool,
}

impl Slice {
    fn of<Id>(
        page: Option<&PullPage>,
        mark: impl Fn(&PullPage) -> PageMark<Id>,
        uuid: impl Fn(Id) -> Uuid,
    ) -> Result<Self, RepositoryError> {
        let Some(page) = page else {
            return Ok(Self::default());
        };
        let limit = Some(i64::try_from(page.limit).map_err(storage)?);
        Ok(match mark(page) {
            PageMark::Start => Self {
                after: None,
                limit,
                none: false,
            },
            PageMark::After(id) => Self {
                after: Some(uuid(id)),
                limit,
                none: false,
            },
            PageMark::Done => Self {
                after: None,
                limit,
                none: true,
            },
        })
    }
}

impl ChangeWindow {
    pub(super) fn since(&self) -> &str {
        &self.since
    }

    pub(super) fn until(&self) -> &str {
        &self.until
    }
}

#[async_trait]
impl SyncRepository for PgSyncRepository {
    async fn changes(
        &self,
        group: GroupId,
        since: Option<SyncCursor>,
        page: Option<PullPage>,
    ) -> Result<Option<GroupChanges>, RepositoryError> {
        let mut transaction = self
            .pool
            .begin_with("BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
            .await
            .map_err(storage)?;
        let until: String = sqlx::query_scalar(OLDEST_RUNNING)
            .fetch_one(&mut *transaction)
            .await
            .map_err(storage)?;
        let cursor = SyncCursor::new(until.parse().map_err(storage)?);
        // A cursor beyond the current transactions comes from another
        // history, say from before a backup was restored into a new
        // cluster: the client starts over.
        let since = since.filter(|since| *since <= cursor);
        let Some(found) = PgGroupRepository::find_in(&mut transaction, group).await? else {
            return Ok(None);
        };
        let window = since.map(|since| ChangeWindow {
            since: since.value().to_string(),
            until,
        });
        let removed_members =
            PgGroupRepository::removed_members_in(&mut transaction, group).await?;
        let categories = PgCategoryRepository::list_in(&mut transaction, group).await?;
        // Only a complete pull comes in pages.
        let page = page.filter(|_| window.is_none());
        let slice = |kind| match kind {
            0 => Slice::of(page.as_ref(), |p| p.expenses, ExpenseId::as_uuid),
            1 => Slice::of(page.as_ref(), |p| p.payments, PaymentId::as_uuid),
            _ => Slice::of(page.as_ref(), |p| p.receipts, ReceiptId::as_uuid),
        };
        let (expenses, deleted_expenses) =
            PgExpenseRepository::changes_in(&mut transaction, group, window.as_ref(), &slice(0)?)
                .await?;
        let (payments, deleted_payments) =
            PgPaymentRepository::changes_in(&mut transaction, group, window.as_ref(), &slice(1)?)
                .await?;
        let (receipts, deleted_receipts) =
            PgReceiptRepository::changes_in(&mut transaction, group, window.as_ref(), &slice(2)?)
                .await?;
        transaction.commit().await.map_err(storage)?;
        let next_page = page.and_then(|page| {
            let expense_ids: Vec<ExpenseId> = expenses.iter().map(|e| e.id).collect();
            let payment_ids: Vec<PaymentId> = payments.iter().map(|p| p.id).collect();
            let receipt_ids: Vec<ReceiptId> = receipts.iter().map(|r| r.id).collect();
            page.next(
                page.mark_after(page.expenses, &expense_ids),
                page.mark_after(page.payments, &payment_ids),
                page.mark_after(page.receipts, &receipt_ids),
            )
        });
        Ok(Some(GroupChanges {
            group: found,
            removed_members,
            categories,
            expenses,
            payments,
            receipts,
            deleted_expenses,
            deleted_payments,
            deleted_receipts,
            cursor,
            complete: window.is_none(),
            next_page,
        }))
    }
}

#[cfg(test)]
mod tests;
