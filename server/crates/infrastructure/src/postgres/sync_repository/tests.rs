//! `PgSyncRepository` against `PostgreSQL`.

use application::ports::{
    CategoryRepository, ExpenseRepository, GroupRepository, PaymentRepository, WriteError,
};
use chrono::NaiveDate;
use domain::{
    CategoryName, Expense, ExpenseDetails, ExpenseTitle, Money, Payers, Payment, PaymentDetails,
    Split,
};

use std::time::Duration;

use sqlx::types::Uuid;

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::{Trip, eur, trip};

struct Repositories {
    pool: PgPool,
    sync: PgSyncRepository,
    expenses: PgExpenseRepository,
    payments: PgPaymentRepository,
    categories: PgCategoryRepository,
}

fn repositories(pool: &PgPool) -> Repositories {
    Repositories {
        pool: pool.clone(),
        sync: PgSyncRepository::new(pool.clone()),
        expenses: PgExpenseRepository::new(pool.clone()),
        payments: PgPaymentRepository::new(pool.clone()),
        categories: PgCategoryRepository::new(pool.clone()),
    }
}

/// `amount` cents on 1 November 2026, paid by Alice for her and Bob.
fn expense(trip: &Trip, title: &str, amount: i64) -> ExpenseDetails {
    ExpenseDetails {
        title: ExpenseTitle::parse(title).unwrap(),
        category: None,
        spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
        amount: Money::new(amount, eur()),
        rate: None,
        payers: Payers::one(trip.alice_member, Money::new(amount, eur())).unwrap(),
        split: Split::Equal(vec![trip.alice_member, trip.bob]),
        note: None,
    }
}

impl Repositories {
    async fn add(&self, trip: &Trip, details: &ExpenseDetails) -> Result<Expense, WriteError> {
        let amounts = details.amounts(eur()).unwrap();
        self.expenses
            .add(trip.id, None, details, &amounts, trip.alice.id)
            .await
    }

    async fn pay(&self, trip: &Trip) -> Payment {
        let details = PaymentDetails {
            from: trip.bob,
            to: trip.alice_member,
            amount: Money::new(3_000, eur()),
            rate: None,
            paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
            note: None,
        };
        self.payments
            .add(trip.id, None, &details, details.amount, trip.alice.id)
            .await
            .unwrap()
    }

    async fn pull(&self, trip: &Trip, since: Option<SyncCursor>) -> GroupChanges {
        self.sync
            .changes(trip.id, since, None)
            .await
            .unwrap()
            .unwrap()
    }

    /// Pulls once every transaction that started so far has ended. Tests
    /// running at the same time hold the cursor back while they write.
    async fn pull_settled(&self, trip: &Trip, since: Option<SyncCursor>) -> GroupChanges {
        let mark: String = sqlx::query_scalar("SELECT pg_current_xact_id()::text")
            .fetch_one(&self.pool)
            .await
            .unwrap();
        let mark: u64 = mark.parse().unwrap();
        for _ in 0..500 {
            let pulled = self.pull(trip, since).await;
            if pulled.cursor.value() > mark {
                return pulled;
            }
            tokio::time::sleep(Duration::from_millis(20)).await;
        }
        panic!("transactions before {mark} did not end within 10 s");
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_first_pull_has_the_whole_group(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let dinner = repos
        .add(&trip, &expense(&trip, "Dinner", 9_000))
        .await
        .unwrap();
    let payment = repos.pay(&trip).await;
    let fuel = repos
        .categories
        .add(
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
            trip.alice.id,
        )
        .await
        .unwrap();

    let pulled = repos.pull(&trip, None).await;
    assert_eq!(
        pulled.group,
        trip.groups.find(trip.id).await.unwrap().unwrap()
    );
    assert_eq!(pulled.removed_members, []);
    assert_eq!(pulled.categories.last(), Some(&fuel));
    assert_eq!(pulled.expenses, vec![dinner]);
    assert_eq!(pulled.payments, vec![payment]);
    assert_eq!(pulled.deleted_expenses, []);
    assert_eq!(pulled.deleted_payments, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_later_pull_has_only_what_changed(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let dinner = repos
        .add(&trip, &expense(&trip, "Dinner", 9_000))
        .await
        .unwrap();
    repos
        .add(&trip, &expense(&trip, "Lunch", 3_000))
        .await
        .unwrap();
    let payment = repos.pay(&trip).await;
    let first = repos.pull_settled(&trip, None).await;

    let taxi = repos
        .add(&trip, &expense(&trip, "Taxi", 2_000))
        .await
        .unwrap();
    let amounts = expense(&trip, "Dinner", 9_500).amounts(eur()).unwrap();
    let dinner = repos
        .expenses
        .update(
            trip.id,
            dinner.id,
            dinner.version,
            &expense(&trip, "Dinner", 9_500),
            &amounts,
            trip.alice.id,
        )
        .await
        .unwrap();
    repos
        .payments
        .delete(trip.id, payment.id, payment.version, trip.alice.id)
        .await
        .unwrap();

    let next = repos.pull_settled(&trip, Some(first.cursor)).await;
    let mut changed = vec![dinner, taxi];
    changed.sort_by_key(|expense| expense.id);
    assert_eq!(next.expenses, changed);
    assert_eq!(next.payments, []);
    assert_eq!(next.deleted_expenses, []);
    assert_eq!(next.deleted_payments, vec![payment.id]);
    assert!(next.cursor > first.cursor);

    let quiet = repos.pull_settled(&trip, Some(next.cursor)).await;
    assert_eq!(quiet.expenses, []);
    assert_eq!(quiet.deleted_payments, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn expenses_that_lose_their_deleted_category_come_again(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let fuel = repos
        .categories
        .add(
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
            trip.alice.id,
        )
        .await
        .unwrap();
    let tank = ExpenseDetails {
        category: Some(fuel.id),
        ..expense(&trip, "Tank", 6_000)
    };
    let tank = repos.add(&trip, &tank).await.unwrap();
    let first = repos.pull_settled(&trip, None).await;

    repos
        .categories
        .delete(trip.id, fuel.id, fuel.version, trip.alice.id)
        .await
        .unwrap();

    let next = repos.pull_settled(&trip, Some(first.cursor)).await;
    assert!(!next.categories.contains(&fuel));
    assert_eq!(next.expenses.len(), 1);
    assert_eq!(next.expenses[0].id, tank.id);
    assert_eq!(next.expenses[0].details.category, None);
}

/// A transaction that started before a pull but commits after it must
/// come with the next pull, also if newer ones committed before the pull.
#[sqlx::test(migrator = "MIGRATOR")]
async fn a_change_that_commits_after_a_pull_comes_with_the_next(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let first = repos.pull_settled(&trip, None).await;

    // An older transaction is still running while a newer one commits.
    let mut older = pool.begin().await.unwrap();
    sqlx::query("SELECT pg_current_xact_id()")
        .execute(&mut *older)
        .await
        .unwrap();
    let slow: Uuid = sqlx::query_scalar(
        "WITH e AS (
             INSERT INTO expenses (group_id, title, spent_on, amount, currency, base_amount,
                                   split_method)
             VALUES ($1, 'Slow', '2026-11-01', 1000, 'EUR', 1000, 'equal') RETURNING id)
         INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
         SELECT $1, id, $2, 1000, 1000 FROM e RETURNING expense_id",
    )
    .bind(trip.id.as_uuid())
    .bind(trip.alice_member.as_uuid())
    .fetch_one(&mut *older)
    .await
    .unwrap();
    let fast = repos
        .add(&trip, &expense(&trip, "Fast", 2_000))
        .await
        .unwrap();

    let during = repos.pull(&trip, Some(first.cursor)).await;
    assert_eq!(during.expenses, [], "the newer one waits too");

    older.commit().await.unwrap();
    let after = repos.pull_settled(&trip, Some(during.cursor)).await;
    let ids: Vec<Uuid> = after.expenses.iter().map(|e| e.id.as_uuid()).collect();
    let mut expected = vec![slow, fast.id.as_uuid()];
    expected.sort();
    assert_eq!(ids, expected);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn removed_members_who_still_owe_come_with_the_group(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    repos
        .add(&trip, &expense(&trip, "Dinner", 9_000))
        .await
        .unwrap();
    trip.groups
        .remove_member(trip.id, trip.bob, 1, trip.alice.id)
        .await
        .unwrap();

    let pulled = repos.pull(&trip, None).await;
    let removed: Vec<_> = pulled.removed_members.iter().map(|m| m.id).collect();
    assert_eq!(removed, vec![trip.bob]);
    assert!(pulled.group.member(trip.bob).is_none());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_deleted_group_has_no_changes(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    assert!(
        repos
            .sync
            .changes(trip.id, None, None)
            .await
            .unwrap()
            .is_none()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_cursor_from_another_history_gets_a_complete_pull(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let dinner = repos
        .add(&trip, &expense(&trip, "Dinner", 9_000))
        .await
        .unwrap();

    let restored = repos.pull(&trip, Some(SyncCursor::new(1 << 62))).await;
    assert!(restored.complete);
    assert_eq!(restored.expenses, vec![dinner]);

    let usual = repos.pull(&trip, Some(restored.cursor)).await;
    assert!(!usual.complete);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn receipts_sync_like_expenses(pool: PgPool) {
    use application::ports::{NewReceipt, ReceiptRepository};
    use domain::{ContentHash, ReceiptId, ReceiptType};

    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let receipts = PgReceiptRepository::new(pool.clone());
    let dinner = repos
        .add(&trip, &expense(&trip, "Dinner", 9_000))
        .await
        .unwrap();
    let receipt = |n: u8| NewReceipt {
        id: ReceiptId::from_uuid(Uuid::from_u128(
            0x0190_0000_0000_7000_8000_0000_0000_0000 + u128::from(n),
        )),
        kind: ReceiptType::Pdf,
        size: 100,
        hash: ContentHash([n; 32]),
        storage_key: format!("receipts/{n}"),
    };
    let first = receipts
        .add(trip.id, dinner.id, &receipt(1), trip.alice.id)
        .await
        .unwrap();
    let pulled = repos.pull_settled(&trip, None).await;
    assert_eq!(pulled.receipts, vec![first.clone()]);

    let second = receipts
        .add(trip.id, dinner.id, &receipt(2), trip.alice.id)
        .await
        .unwrap();
    receipts
        .delete(trip.id, dinner.id, first.id, first.version, trip.alice.id)
        .await
        .unwrap();
    // The purge after the deletion is no change for clients.
    receipts.purged(first.id).await.unwrap();

    let next = repos.pull_settled(&trip, Some(pulled.cursor)).await;
    assert_eq!(next.receipts, vec![second]);
    assert_eq!(next.deleted_receipts, vec![first.id]);
    assert_eq!(next.expenses, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_complete_pull_comes_in_pages_that_add_up_to_the_whole(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    for n in 0..5 {
        repos
            .add(&trip, &expense(&trip, &format!("Dinner {n}"), 1_000 + n))
            .await
            .unwrap();
    }
    for _ in 0..2 {
        repos.pay(&trip).await;
    }
    let whole = repos.pull(&trip, None).await;
    assert_eq!(whole.next_page, None);

    let mut page = Some(PullPage::first(2));
    let (mut expenses, mut payments, mut pages) = (Vec::new(), Vec::new(), 0);
    while let Some(asked) = page {
        let pulled = repos
            .sync
            .changes(trip.id, None, Some(asked))
            .await
            .unwrap()
            .unwrap();
        assert!(pulled.complete);
        assert!(pulled.expenses.len() <= 2 && pulled.payments.len() <= 2);
        expenses.extend(pulled.expenses);
        payments.extend(pulled.payments);
        page = pulled.next_page;
        pages += 1;
    }

    // Five expenses in pages of two: three pages, the payments done after
    // the second.
    assert_eq!(pages, 3);
    assert_eq!(expenses, whole.expenses);
    assert_eq!(payments, whole.payments);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_incremental_pull_comes_whole(pool: PgPool) {
    let trip = trip(&pool).await;
    let repos = repositories(&pool);
    let first = repos.pull_settled(&trip, None).await;
    for n in 0..3 {
        repos
            .add(&trip, &expense(&trip, &format!("Lunch {n}"), 500 + n))
            .await
            .unwrap();
    }

    // Wait until the writes are behind the cursor, as `pull_settled` does.
    repos.pull_settled(&trip, Some(first.cursor)).await;
    let changes = repos
        .sync
        .changes(trip.id, Some(first.cursor), Some(PullPage::first(1)))
        .await
        .unwrap()
        .unwrap();

    assert_eq!(changes.expenses.len(), 3);
    assert_eq!(changes.next_page, None);
}
