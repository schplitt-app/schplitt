//! `PgChangeFeed` against `PostgreSQL`.

use std::time::Duration;

use application::ports::CategoryRepository;
use domain::CategoryId;

use super::*;
use crate::postgres::testing::{Trip, trip, user};
use crate::postgres::{MIGRATOR, PgCategoryRepository};

/// Alice's trip with Bob as a member who signed up, not a placeholder;
/// Carol stays a placeholder.
struct Setup {
    pool: PgPool,
    feed: PgChangeFeed,
    trip: Trip,
    bob: UserId,
    bob_member: Uuid,
}

async fn setup(pool: &PgPool) -> Setup {
    let trip = trip(pool).await;
    let bob = user(pool, "bob", "Bob").await;
    let bob_member = sqlx::query_scalar(
        "INSERT INTO group_members (group_id, user_id) VALUES ($1, $2) RETURNING id",
    )
    .bind(trip.id.as_uuid())
    .bind(bob.id.as_uuid())
    .fetch_one(pool)
    .await
    .unwrap();
    let setup = Setup {
        pool: pool.clone(),
        feed: PgChangeFeed::new(pool.clone()),
        trip,
        bob: bob.id,
        bob_member,
    };
    // Bob joining is news too; the tests start after it.
    setup.take_settled().await;
    setup
}

impl Setup {
    fn alice(&self) -> UserId {
        self.trip.alice.id
    }

    /// An expense Alice recorded, paid by `payer` for `sharers`.
    async fn expense(&self, payer: Uuid, sharers: &[Uuid]) -> Uuid {
        let id: Uuid = sqlx::query_scalar(
            "INSERT INTO expenses (group_id, title, spent_on, amount, currency, base_amount,
                                   split_method, created_by, updated_by)
             VALUES ($1, 'Dinner', '2026-11-05', 9000, 'EUR', 9000, 'equal', $2, $2)
             RETURNING id",
        )
        .bind(self.trip.id.as_uuid())
        .bind(self.alice().as_uuid())
        .fetch_one(&self.pool)
        .await
        .unwrap();
        sqlx::query(
            "INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
             VALUES ($1, $2, $3, 9000, 9000)",
        )
        .bind(self.trip.id.as_uuid())
        .bind(id)
        .bind(payer)
        .execute(&self.pool)
        .await
        .unwrap();
        for sharer in sharers {
            sqlx::query(
                "INSERT INTO expense_shares (group_id, expense_id, member_id, amount, base_amount)
                 VALUES ($1, $2, $3, 0, 0)",
            )
            .bind(self.trip.id.as_uuid())
            .bind(id)
            .bind(sharer)
            .execute(&self.pool)
            .await
            .unwrap();
        }
        id
    }

    /// Bob or Alice changes the expense, or deletes it.
    async fn update(&self, id: Uuid, by: UserId, deleted: bool) {
        sqlx::query(
            "UPDATE expenses
             SET version = version + 1, updated_by = $2,
                 deleted_at = CASE WHEN $3 THEN now() END
             WHERE id = $1",
        )
        .bind(id)
        .bind(by.as_uuid())
        .bind(deleted)
        .execute(&self.pool)
        .await
        .unwrap();
    }

    /// `by` saves the expense with `member`'s share alone, as the
    /// repository does: in one transaction, replacing the shares.
    async fn keep_only(&self, id: Uuid, member: Uuid, by: UserId) {
        let mut transaction = self.pool.begin().await.unwrap();
        sqlx::query("DELETE FROM expense_shares WHERE expense_id = $1")
            .bind(id)
            .execute(&mut *transaction)
            .await
            .unwrap();
        sqlx::query(
            "INSERT INTO expense_shares (group_id, expense_id, member_id, amount, base_amount)
             VALUES ($1, $2, $3, 0, 0)",
        )
        .bind(self.trip.id.as_uuid())
        .bind(id)
        .bind(member)
        .execute(&mut *transaction)
        .await
        .unwrap();
        sqlx::query("UPDATE expenses SET version = version + 1, updated_by = $2 WHERE id = $1")
            .bind(id)
            .bind(by.as_uuid())
            .execute(&mut *transaction)
            .await
            .unwrap();
        transaction.commit().await.unwrap();
    }

    async fn cursor(&self) -> u64 {
        let cursor: String = sqlx::query_scalar("SELECT tx::text FROM notification_cursor")
            .fetch_one(&self.pool)
            .await
            .unwrap();
        cursor.parse().unwrap()
    }

    /// Takes the changes once every transaction that started so far has
    /// ended. Tests running at the same time hold the oldest running
    /// transaction back while they write.
    async fn take_settled(&self) -> Vec<NotificationEvent> {
        let mark: String = sqlx::query_scalar("SELECT pg_current_xact_id()::text")
            .fetch_one(&self.pool)
            .await
            .unwrap();
        let mark: u64 = mark.parse().unwrap();
        for _ in 0..500 {
            let oldest: String = sqlx::query_scalar(OLDEST_RUNNING)
                .fetch_one(&self.pool)
                .await
                .unwrap();
            if oldest.parse::<u64>().unwrap() > mark {
                return self.feed.take().await.unwrap();
            }
            tokio::time::sleep(Duration::from_millis(20)).await;
        }
        panic!("transactions before {mark} did not end within 10 s");
    }
}

fn expense(id: Uuid, kind: ChangeKind) -> Subject {
    Subject::Expense(ExpenseId::from_uuid(id), kind)
}

/// What each event is about and who caused it.
fn summary(events: &[NotificationEvent]) -> Vec<(Subject, Option<UserId>)> {
    events
        .iter()
        .map(|event| (event.notification.subject, event.actor))
        .collect()
}

fn sorted(mut users: Vec<UserId>) -> Vec<UserId> {
    users.sort();
    users
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn names_each_change_once_with_the_users_the_entry_names(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    let carol = setup.trip.carol.as_uuid();
    let id = setup
        .expense(alice_member, &[alice_member, setup.bob_member, carol])
        .await;

    let changes = setup.take_settled().await;

    assert_eq!(
        summary(&changes),
        [(expense(id, ChangeKind::Created), Some(setup.alice()))]
    );
    assert_eq!(changes[0].notification.group, setup.trip.id);
    // Alice pays and shares, Carol is a placeholder.
    let mut participants = changes[0].participants.clone();
    participants.sort();
    let mut expected = vec![setup.alice(), setup.bob];
    expected.sort();
    assert_eq!(participants, expected);
    assert_eq!(setup.feed.take().await.unwrap(), []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn changes_and_deletions_name_who_made_them(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    let id = setup.expense(alice_member, &[setup.bob_member]).await;
    setup.take_settled().await;

    setup.update(id, setup.bob, false).await;
    setup.update(id, setup.bob, false).await;
    let changed = setup.take_settled().await;
    setup.update(id, setup.alice(), true).await;
    let deleted = setup.take_settled().await;

    // Bob's two changes come as one.
    assert_eq!(
        summary(&changed),
        [(expense(id, ChangeKind::Changed), Some(setup.bob))]
    );
    assert_eq!(
        summary(&deleted),
        [(expense(id, ChangeKind::Deleted), Some(setup.alice()))]
    );
    assert_eq!(deleted[0].participants.len(), 2);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_taken_off_an_expense_hear_of_the_change(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    let id = setup
        .expense(alice_member, &[alice_member, setup.bob_member])
        .await;
    setup.take_settled().await;

    setup.keep_only(id, alice_member, setup.alice()).await;
    let changed = setup.take_settled().await;

    assert_eq!(
        summary(&changed),
        [(expense(id, ChangeKind::Changed), Some(setup.alice()))]
    );
    assert_eq!(changed[0].recipients(), [setup.bob]);
    // Read once, then forgotten.
    let left: i64 = sqlx::query_scalar("SELECT count(*) FROM removed_participants")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(left, 0);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_taken_off_hear_only_of_the_change_that_did_it(pool: PgPool) {
    let setup = setup(&pool).await;
    let carol = user(&pool, "carol", "Carol").await.id;
    let alice_member = setup.trip.alice_member.as_uuid();
    let id = setup
        .expense(alice_member, &[alice_member, setup.bob_member])
        .await;
    setup.take_settled().await;

    // In one window: Alice edits, Carol edits, Alice takes Bob off, Carol
    // edits once more.
    setup.update(id, setup.alice(), false).await;
    setup.update(id, carol, false).await;
    setup.keep_only(id, alice_member, setup.alice()).await;
    setup.update(id, carol, false).await;
    let changed = setup.take_settled().await;

    let recipients = |author| {
        let mut by_author = changed.iter().filter(|event| event.actor == Some(author));
        let event = by_author.next().unwrap();
        assert!(by_author.next().is_none());
        event.recipients()
    };
    assert_eq!(recipients(setup.alice()), [setup.bob]);
    assert_eq!(recipients(carol), [setup.alice()]);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn payments_name_their_sender_and_receiver(pool: PgPool) {
    let setup = setup(&pool).await;
    let id: Uuid = sqlx::query_scalar(
        "INSERT INTO settlements (group_id, from_member_id, to_member_id, amount, currency,
                                  base_amount, settled_on, created_by)
         VALUES ($1, $2, $3, 2000, 'EUR', 2000, '2026-11-05', $4) RETURNING id",
    )
    .bind(setup.trip.id.as_uuid())
    .bind(setup.bob_member)
    .bind(setup.trip.alice_member.as_uuid())
    .bind(setup.bob.as_uuid())
    .fetch_one(&pool)
    .await
    .unwrap();

    let changes = setup.take_settled().await;

    assert_eq!(
        summary(&changes),
        [(
            Subject::Payment(PaymentId::from_uuid(id), ChangeKind::Created),
            Some(setup.bob)
        )]
    );
    let mut participants = changes[0].participants.clone();
    participants.sort();
    let mut expected = vec![setup.alice(), setup.bob];
    expected.sort();
    assert_eq!(participants, expected);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_who_muted_the_group_or_left_are_not_participants(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    sqlx::query("INSERT INTO muted_groups (group_id, member_id) VALUES ($1, $2)")
        .bind(setup.trip.id.as_uuid())
        .bind(setup.bob_member)
        .execute(&pool)
        .await
        .unwrap();
    setup.expense(alice_member, &[setup.bob_member]).await;
    let muted = setup.take_settled().await;
    // Leaving also unmutes.
    sqlx::query("UPDATE group_members SET deleted_at = now() WHERE id = $1")
        .bind(setup.bob_member)
        .execute(&pool)
        .await
        .unwrap();
    setup.expense(alice_member, &[setup.bob_member]).await;
    let left = setup.take_settled().await;

    assert_eq!(muted[0].participants, [setup.alice()]);
    assert_eq!(left[0].participants, [setup.alice()]);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn what_nobody_needs_to_hear_about_is_left_out(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    // Created and deleted before the job ran: only the deletion counts.
    let gone = setup.expense(alice_member, &[alice_member]).await;
    setup.update(gone, setup.bob, true).await;
    // Deleting a category changes its expenses as a side effect.
    let food: Uuid = sqlx::query_scalar(
        "INSERT INTO categories (group_id, name) VALUES ($1, 'Food') RETURNING id",
    )
    .bind(setup.trip.id.as_uuid())
    .fetch_one(&pool)
    .await
    .unwrap();
    let lunch = setup.expense(alice_member, &[alice_member]).await;
    sqlx::query("UPDATE expenses SET category_id = $2 WHERE id = $1")
        .bind(lunch)
        .bind(food)
        .execute(&pool)
        .await
        .unwrap();
    // Too old to be news.
    let old = setup.expense(alice_member, &[alice_member]).await;
    sqlx::query(
        "UPDATE change_log SET created_at = now() - interval '11 minutes' WHERE entity_id = $1",
    )
    .bind(old)
    .execute(&pool)
    .await
    .unwrap();
    setup.take_settled().await;
    let mut transaction = pool.begin().await.unwrap();
    sqlx::query("UPDATE categories SET deleted_at = now() WHERE id = $1")
        .bind(food)
        .execute(&mut *transaction)
        .await
        .unwrap();
    sqlx::query("UPDATE expenses SET category_id = NULL, version = version + 1 WHERE id = $1")
        .bind(lunch)
        .execute(&mut *transaction)
        .await
        .unwrap();
    transaction.commit().await.unwrap();
    let side_effect = setup.take_settled().await;

    assert_eq!(side_effect, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_created_and_deleted_entry_comes_as_its_deletion_only(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    let gone = setup.expense(alice_member, &[alice_member]).await;
    setup.update(gone, setup.bob, true).await;

    let changes = setup.take_settled().await;

    assert_eq!(
        summary(&changes),
        [(expense(gone, ChangeKind::Deleted), Some(setup.bob))]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn changes_of_deleted_groups_are_left_out(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    setup.expense(alice_member, &[alice_member]).await;
    sqlx::query("UPDATE groups SET deleted_at = now() WHERE id = $1")
        .bind(setup.trip.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();

    assert_eq!(setup.take_settled().await, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_cursor_moves_only_past_changes(pool: PgPool) {
    let setup = setup(&pool).await;
    let alice_member = setup.trip.alice_member.as_uuid();
    setup.expense(alice_member, &[alice_member]).await;
    setup.take_settled().await;
    let after_changes = setup.cursor().await;
    // Not logged.
    sqlx::query("UPDATE groups SET name = 'Rome' WHERE id = $1")
        .bind(setup.trip.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();

    assert_eq!(setup.feed.take().await.unwrap(), []);
    assert_eq!(setup.cursor().await, after_changes);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_cursor_from_another_history_starts_over(pool: PgPool) {
    let setup = setup(&pool).await;
    sqlx::query("UPDATE notification_cursor SET tx = '999999999999'")
        .execute(&pool)
        .await
        .unwrap();
    let alice_member = setup.trip.alice_member.as_uuid();
    setup.expense(alice_member, &[alice_member]).await;

    assert_eq!(setup.feed.take().await.unwrap(), []);
    assert!(setup.cursor().await < 999_999_999_999);
    // The first expense may come too: tests running at the same time can
    // hold the new cursor back before it.
    let id = setup.expense(alice_member, &[alice_member]).await;
    assert!(
        summary(&setup.take_settled().await)
            .contains(&(expense(id, ChangeKind::Created), Some(setup.alice())))
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn everyone_hears_who_joined_except_the_newcomer(pool: PgPool) {
    let setup = setup(&pool).await;
    let dave = user(&pool, "dave", "Dave").await;
    // Dave takes over Carol, the placeholder.
    sqlx::query("UPDATE group_members SET user_id = $2, version = version + 1 WHERE id = $1")
        .bind(setup.trip.carol.as_uuid())
        .bind(dave.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();

    let events = setup.take_settled().await;

    assert_eq!(
        summary(&events),
        [(Subject::MemberJoined(setup.trip.carol), Some(dave.id))]
    );
    assert_eq!(
        sorted(events[0].participants.clone()),
        sorted(vec![setup.alice(), setup.bob, dave.id])
    );
    assert_eq!(
        sorted(events[0].recipients()),
        sorted(vec![setup.alice(), setup.bob])
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn creating_a_group_is_no_join(pool: PgPool) {
    let setup = setup(&pool).await;
    trip(&pool).await;

    assert_eq!(setup.take_settled().await, []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_reminder_reaches_the_member_reminded(pool: PgPool) {
    let setup = setup(&pool).await;
    sqlx::query(
        "INSERT INTO payment_reminders (group_id, sender_id, member_id) VALUES ($1, $2, $3)",
    )
    .bind(setup.trip.id.as_uuid())
    .bind(setup.trip.alice_member.as_uuid())
    .bind(setup.bob_member)
    .execute(&pool)
    .await
    .unwrap();

    let events = setup.take_settled().await;

    assert_eq!(
        summary(&events),
        [(
            Subject::PaymentReminder(setup.trip.alice_member),
            Some(setup.alice())
        )]
    );
    assert_eq!(events[0].participants, [setup.bob]);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn reminders_to_members_who_muted_the_group_reach_nobody(pool: PgPool) {
    let setup = setup(&pool).await;
    sqlx::query("INSERT INTO muted_groups (group_id, member_id) VALUES ($1, $2)")
        .bind(setup.trip.id.as_uuid())
        .bind(setup.bob_member)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query(
        "INSERT INTO payment_reminders (group_id, sender_id, member_id) VALUES ($1, $2, $3)",
    )
    .bind(setup.trip.id.as_uuid())
    .bind(setup.trip.alice_member.as_uuid())
    .bind(setup.bob_member)
    .execute(&pool)
    .await
    .unwrap();

    let events = setup.take_settled().await;

    assert_eq!(events.len(), 1);
    assert_eq!(events[0].participants, []);
}

/// Expenses lose a built-in category as a side effect of deleting it, so
/// nobody is notified about each of them.
#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_a_built_in_category_notifies_nobody(pool: PgPool) {
    let setup = setup(&pool).await;
    let groceries = Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0001);
    let id = setup
        .expense(setup.trip.alice_member.as_uuid(), &[setup.bob_member])
        .await;
    sqlx::query("UPDATE expenses SET category_id = $2 WHERE id = $1")
        .bind(id)
        .bind(groceries)
        .execute(&pool)
        .await
        .unwrap();
    setup.take_settled().await;

    let categories = PgCategoryRepository::new(pool.clone());
    let category = CategoryId::from_uuid(groceries);
    categories
        .delete_built_in(setup.trip.id, category, setup.alice())
        .await
        .unwrap();
    let cleared: Option<Uuid> =
        sqlx::query_scalar("SELECT category_id FROM expenses WHERE id = $1")
            .bind(id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(cleared, None);
    assert_eq!(summary(&setup.take_settled().await), []);

    // Later changes are news again.
    setup.update(id, setup.bob, false).await;
    assert_eq!(
        summary(&setup.take_settled().await),
        [(expense(id, ChangeKind::Changed), Some(setup.bob))]
    );
}
