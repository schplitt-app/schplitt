//! Schema tests: each one runs against a fresh database with all migrations
//! applied. They check the constraints that protect the data even if
//! application code gets something wrong. Every constraint gets a test that
//! checks the exact kind of violation.

use infrastructure::postgres::MIGRATOR;
use sqlx::PgPool;
use sqlx::error::ErrorKind;
use sqlx::types::Uuid;

async fn user(pool: &PgPool, subject: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO users (issuer, subject, display_name)
         VALUES ('https://auth.example', $1, 'Test') RETURNING id",
    )
    .bind(subject)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn group(pool: &PgPool) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO groups (name, base_currency) VALUES ('Trip', 'EUR') RETURNING id",
    )
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn placeholder(pool: &PgPool, group_id: Uuid, name: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO group_members (group_id, display_name) VALUES ($1, $2) RETURNING id",
    )
    .bind(group_id)
    .bind(name)
    .fetch_one(pool)
    .await
    .unwrap()
}

/// A 90 € dinner that `payer_id` paid alone.
async fn expense(pool: &PgPool, group_id: Uuid, payer_id: Uuid) -> Uuid {
    let id = sqlx::query_scalar(
        "INSERT INTO expenses (group_id, title, spent_on, amount, currency, base_amount,
                               split_method)
         VALUES ($1, 'Dinner', '2026-10-29', 9000, 'EUR', 9000, 'equal')
         RETURNING id",
    )
    .bind(group_id)
    .fetch_one(pool)
    .await
    .unwrap();
    sqlx::query(PAYER)
        .bind(group_id)
        .bind(id)
        .bind(payer_id)
        .bind(9000_i64)
        .execute(pool)
        .await
        .unwrap();
    id
}

const PAYER: &str = "
    INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
    VALUES ($1, $2, $3, $4, $4)";

fn kind(result: Result<impl Sized, sqlx::Error>) -> ErrorKind {
    match result {
        Err(sqlx::Error::Database(error)) => error.kind(),
        Err(other) => panic!("expected a database error, got {other}"),
        Ok(_) => panic!("expected a constraint violation"),
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn seeds_the_built_in_categories(pool: PgPool) {
    let keys: Vec<String> =
        sqlx::query_scalar("SELECT key FROM categories WHERE group_id IS NULL ORDER BY id")
            .fetch_all(&pool)
            .await
            .unwrap();
    assert_eq!(keys.first().map(String::as_str), Some("groceries"));
    assert_eq!(keys.last().map(String::as_str), Some("other"));
    assert_eq!(keys.len(), 12);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn identifies_users_by_issuer_and_subject(pool: PgPool) {
    user(&pool, "alice").await;
    let duplicate = sqlx::query(
        "INSERT INTO users (issuer, subject, display_name)
         VALUES ('https://auth.example', 'alice', 'Alice again')",
    )
    .execute(&pool)
    .await;
    assert_eq!(kind(duplicate), ErrorKind::UniqueViolation);

    let other_issuer = sqlx::query(
        "INSERT INTO users (issuer, subject, display_name)
         VALUES ('https://other.example', 'alice', 'Alice elsewhere')",
    )
    .execute(&pool)
    .await;
    assert!(other_issuer.is_ok());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_account_is_approved_or_declined_not_both(pool: PgPool) {
    let alice = user(&pool, "alice").await;

    let both =
        sqlx::query("UPDATE users SET approved_at = now(), declined_at = now() WHERE id = $1")
            .bind(alice)
            .execute(&pool)
            .await;
    assert_eq!(kind(both), ErrorKind::CheckViolation);

    let declined =
        sqlx::query("UPDATE users SET approved_at = NULL, declined_at = now() WHERE id = $1")
            .bind(alice)
            .execute(&pool)
            .await;
    assert!(declined.is_ok());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn declined_identities_are_kept_once(pool: PgPool) {
    let insert = "INSERT INTO declined_identities (issuer, subject)
                  VALUES ('https://auth.example', 'ada')";
    sqlx::query(insert).execute(&pool).await.unwrap();

    let twice = sqlx::query(insert).execute(&pool).await;
    assert_eq!(kind(twice), ErrorKind::UniqueViolation);
    let empty = sqlx::query(
        "INSERT INTO declined_identities (issuer, subject) VALUES ('https://auth.example', '')",
    )
    .execute(&pool)
    .await;
    assert_eq!(kind(empty), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_are_users_or_named_placeholders(pool: PgPool) {
    let group_id = group(&pool).await;
    let alice = user(&pool, "alice").await;

    let neither = sqlx::query("INSERT INTO group_members (group_id) VALUES ($1)")
        .bind(group_id)
        .execute(&pool)
        .await;
    assert_eq!(kind(neither), ErrorKind::CheckViolation);

    let insert_alice = "INSERT INTO group_members (group_id, user_id) VALUES ($1, $2)";
    sqlx::query(insert_alice)
        .bind(group_id)
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
    let twice = sqlx::query(insert_alice)
        .bind(group_id)
        .bind(alice)
        .execute(&pool)
        .await;
    assert_eq!(kind(twice), ErrorKind::UniqueViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn payers_and_shares_cannot_reference_members_of_another_group(pool: PgPool) {
    let trip = group(&pool).await;
    let flat = group(&pool).await;
    let payer = placeholder(&pool, trip, "Alice").await;
    let stranger = placeholder(&pool, flat, "Mallory").await;
    let expense_id = expense(&pool, trip, payer).await;

    for insert in [
        "INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
         VALUES ($1, $2, $3, 9000, 9000)",
        "INSERT INTO expense_shares (group_id, expense_id, member_id, amount, base_amount)
         VALUES ($1, $2, $3, 9000, 9000)",
    ] {
        let foreign_member = sqlx::query(insert)
            .bind(trip)
            .bind(expense_id)
            .bind(stranger)
            .execute(&pool)
            .await;
        assert_eq!(kind(foreign_member), ErrorKind::ForeignKeyViolation);

        let foreign_group = sqlx::query(insert)
            .bind(flat)
            .bind(expense_id)
            .bind(stranger)
            .execute(&pool)
            .await;
        assert_eq!(kind(foreign_group), ErrorKind::ForeignKeyViolation);
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn payers_pay_a_positive_amount_once(pool: PgPool) {
    let trip = group(&pool).await;
    let alice = placeholder(&pool, trip, "Alice").await;
    let bob = placeholder(&pool, trip, "Bob").await;
    let expense_id = expense(&pool, trip, alice).await;

    let twice = sqlx::query(PAYER)
        .bind(trip)
        .bind(expense_id)
        .bind(alice)
        .bind(100_i64)
        .execute(&pool)
        .await;
    assert_eq!(kind(twice), ErrorKind::UniqueViolation);
    let nothing = sqlx::query(PAYER)
        .bind(trip)
        .bind(expense_id)
        .bind(bob)
        .bind(0_i64)
        .execute(&pool)
        .await;
    assert_eq!(kind(nothing), ErrorKind::CheckViolation);
    let converted_to_nothing = sqlx::query(
        "INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
         VALUES ($1, $2, $3, 1, -1)",
    )
    .bind(trip)
    .bind(expense_id)
    .bind(bob)
    .execute(&pool)
    .await;
    assert_eq!(kind(converted_to_nothing), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_an_expense_deletes_its_payers_and_shares(pool: PgPool) {
    let trip = group(&pool).await;
    let payer = placeholder(&pool, trip, "Alice").await;
    let expense_id = expense(&pool, trip, payer).await;
    sqlx::query(
        "INSERT INTO expense_shares (group_id, expense_id, member_id, amount, base_amount)
         VALUES ($1, $2, $3, 9000, 9000)",
    )
    .bind(trip)
    .bind(expense_id)
    .bind(payer)
    .execute(&pool)
    .await
    .unwrap();

    sqlx::query("DELETE FROM expenses WHERE id = $1")
        .bind(expense_id)
        .execute(&pool)
        .await
        .unwrap();
    let left: i64 = sqlx::query_scalar(
        "SELECT (SELECT count(*) FROM expense_payers) + (SELECT count(*) FROM expense_shares)",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(left, 0);
}

/// Inserts a 100.00 USD expense with the given rate, source and base amount.
async fn usd_expense(
    pool: &PgPool,
    rate: Option<&str>,
    source: Option<&str>,
    base_amount: i64,
) -> Result<(), sqlx::Error> {
    let trip = group(pool).await;
    sqlx::query(
        "INSERT INTO expenses (group_id, title, spent_on, amount, currency, exchange_rate,
                               rate_source, base_amount, split_method)
         VALUES ($1, 'Taxi', '2026-10-29', 10000, 'USD', $2::numeric, $3, $4, 'equal')",
    )
    .bind(trip)
    .bind(rate)
    .bind(source)
    .bind(base_amount)
    .execute(pool)
    .await
    .map(|_| ())
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn exchange_rates_need_a_source_and_are_never_rounded(pool: PgPool) {
    assert!(
        usd_expense(&pool, Some("0.9234"), Some("manual"), 9234)
            .await
            .is_ok()
    );
    assert!(
        usd_expense(&pool, Some("0.1234567891"), Some("ecb"), 1235)
            .await
            .is_ok()
    );

    let without_source = usd_expense(&pool, Some("0.9234"), None, 9234).await;
    assert_eq!(kind(without_source), ErrorKind::CheckViolation);
    // numeric(20, 10) would round this to 0.1234567891 without an error.
    let eleven_decimals = usd_expense(&pool, Some("0.12345678905"), Some("manual"), 1235).await;
    assert_eq!(kind(eleven_decimals), ErrorKind::CheckViolation);
    let too_large = usd_expense(&pool, Some("10000000000"), Some("manual"), 1).await;
    assert_eq!(kind(too_large), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn base_amount_equals_amount_without_a_rate(pool: PgPool) {
    assert!(usd_expense(&pool, None, None, 10_000).await.is_ok());
    let forgotten = usd_expense(&pool, None, None, 0).await;
    assert_eq!(kind(forgotten), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn expenses_only_use_categories_of_their_group(pool: PgPool) {
    let trip = group(&pool).await;
    let flat = group(&pool).await;
    let payer = placeholder(&pool, trip, "Alice").await;
    let custom = "INSERT INTO categories (group_id, name) VALUES ($1, $2) RETURNING id";
    let ski_pass: Uuid = sqlx::query_scalar(custom)
        .bind(trip)
        .bind("Ski pass")
        .fetch_one(&pool)
        .await
        .unwrap();
    let cleaning: Uuid = sqlx::query_scalar(custom)
        .bind(flat)
        .bind("Cleaning")
        .fetch_one(&pool)
        .await
        .unwrap();
    let groceries: Uuid = sqlx::query_scalar("SELECT id FROM categories WHERE key = 'groceries'")
        .fetch_one(&pool)
        .await
        .unwrap();

    let expense_id = expense(&pool, trip, payer).await;
    let set_category = "UPDATE expenses SET category_id = $2 WHERE id = $1";
    for allowed in [groceries, ski_pass] {
        let result = sqlx::query(set_category)
            .bind(expense_id)
            .bind(allowed)
            .execute(&pool)
            .await;
        assert!(result.is_ok());
    }
    let foreign = sqlx::query(set_category)
        .bind(expense_id)
        .bind(cleaning)
        .execute(&pool)
        .await;
    assert_eq!(kind(foreign), ErrorKind::ForeignKeyViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn settlements_go_between_different_members(pool: PgPool) {
    let trip = group(&pool).await;
    let alice = placeholder(&pool, trip, "Alice").await;
    let to_self = sqlx::query(
        "INSERT INTO settlements (group_id, from_member_id, to_member_id, amount, currency,
                                  base_amount, settled_on)
         VALUES ($1, $2, $2, 100, 'EUR', 100, '2026-10-29')",
    )
    .bind(trip)
    .bind(alice)
    .execute(&pool)
    .await;
    assert_eq!(kind(to_self), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn invites_store_a_hash_and_respect_max_uses(pool: PgPool) {
    let trip = group(&pool).await;
    let insert = "INSERT INTO invites (group_id, token_hash, expires_at, max_uses, uses)
                  VALUES ($1, $2, now() + interval '7 days', $3, $4)";

    let not_a_hash = sqlx::query(insert)
        .bind(trip)
        .bind(b"plain-token".as_slice())
        .bind(Some(1))
        .bind(0)
        .execute(&pool)
        .await;
    assert_eq!(kind(not_a_hash), ErrorKind::CheckViolation);

    let used_up = sqlx::query(insert)
        .bind(trip)
        .bind([7_u8; 32].as_slice())
        .bind(Some(1))
        .bind(2)
        .execute(&pool)
        .await;
    assert_eq!(kind(used_up), ErrorKind::CheckViolation);

    let unlimited = sqlx::query(insert)
        .bind(trip)
        .bind([7_u8; 32].as_slice())
        .bind(None::<i32>)
        .bind(5)
        .execute(&pool)
        .await;
    assert!(unlimited.is_ok());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn web_sessions_store_a_hash_and_end_after_they_start(pool: PgPool) {
    let alice = user(&pool, "alice").await;
    let insert = "INSERT INTO web_sessions (token_hash, user_id, id_token, expires_at)
                  VALUES ($1, $2, 'header.claims.signature', now() + $3 * interval '1 day')";

    let not_a_hash = sqlx::query(insert)
        .bind(b"plain-token".as_slice())
        .bind(alice)
        .bind(30)
        .execute(&pool)
        .await;
    assert_eq!(kind(not_a_hash), ErrorKind::CheckViolation);

    let already_over = sqlx::query(insert)
        .bind([7_u8; 32].as_slice())
        .bind(alice)
        .bind(-1)
        .execute(&pool)
        .await;
    assert_eq!(kind(already_over), ErrorKind::CheckViolation);

    let session = sqlx::query(insert)
        .bind([7_u8; 32].as_slice())
        .bind(alice)
        .bind(30)
        .execute(&pool)
        .await;
    assert!(session.is_ok());

    let same_token = sqlx::query(insert)
        .bind([7_u8; 32].as_slice())
        .bind(alice)
        .bind(30)
        .execute(&pool)
        .await;
    assert_eq!(kind(same_token), ErrorKind::UniqueViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_a_user_ends_their_web_sessions(pool: PgPool) {
    let alice = user(&pool, "alice").await;
    sqlx::query(
        "INSERT INTO web_sessions (token_hash, user_id, id_token, expires_at)
         VALUES ($1, $2, 'header.claims.signature', now() + interval '30 days')",
    )
    .bind([7_u8; 32].as_slice())
    .bind(alice)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query("DELETE FROM users WHERE id = $1")
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
    let left: i64 = sqlx::query_scalar("SELECT count(*) FROM web_sessions")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(left, 0);
}

async fn owner(pool: &PgPool, group_id: Uuid, subject: &str) -> Uuid {
    let user_id = user(pool, subject).await;
    sqlx::query_scalar(
        "INSERT INTO group_members (group_id, user_id, role) VALUES ($1, $2, 'owner')
         RETURNING id",
    )
    .bind(group_id)
    .bind(user_id)
    .fetch_one(pool)
    .await
    .unwrap()
}

/// The constraint a violation names, for violations raised by triggers.
fn constraint(result: Result<impl Sized, sqlx::Error>) -> String {
    match result {
        Err(sqlx::Error::Database(error)) => {
            assert_eq!(error.kind(), ErrorKind::CheckViolation);
            error.constraint().unwrap_or_default().to_owned()
        }
        Err(other) => panic!("expected a database error, got {other}"),
        Ok(_) => panic!("expected a constraint violation"),
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn groups_trust_their_members_by_default(pool: PgPool) {
    let group_id = group(&pool).await;
    let permissions: (bool, bool, bool) = sqlx::query_as(
        "SELECT members_can_invite, members_can_manage_members, members_can_edit_all_entries
         FROM groups WHERE id = $1",
    )
    .bind(group_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(permissions, (true, true, true));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn placeholders_cannot_own_a_group(pool: PgPool) {
    let group_id = group(&pool).await;
    let bob = placeholder(&pool, group_id, "Bob").await;
    let promoted = sqlx::query("UPDATE group_members SET role = 'owner' WHERE id = $1")
        .bind(bob)
        .execute(&pool)
        .await;
    assert_eq!(constraint(promoted), "group_members_owner_is_user");
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_group_keeps_its_last_owner(pool: PgPool) {
    let group_id = group(&pool).await;
    let alice = owner(&pool, group_id, "alice").await;
    for change in [
        "UPDATE group_members SET role = 'member' WHERE id = $1",
        "UPDATE group_members SET deleted_at = now() WHERE id = $1",
        "DELETE FROM group_members WHERE id = $1",
    ] {
        let result = sqlx::query(change).bind(alice).execute(&pool).await;
        assert_eq!(
            constraint(result),
            "group_members_owner_required",
            "{change}"
        );
    }

    // With a second owner, either may step down.
    owner(&pool, group_id, "bob").await;
    sqlx::query("UPDATE group_members SET role = 'member' WHERE id = $1")
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_last_owner_of_a_deleted_group_may_leave(pool: PgPool) {
    let group_id = group(&pool).await;
    let alice = owner(&pool, group_id, "alice").await;
    sqlx::query("UPDATE groups SET deleted_at = now() WHERE id = $1")
        .bind(group_id)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query("UPDATE group_members SET deleted_at = now() WHERE id = $1")
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn two_owners_cannot_step_down_at_the_same_time(pool: PgPool) {
    let group_id = group(&pool).await;
    let alice = owner(&pool, group_id, "alice").await;
    let bob = owner(&pool, group_id, "bob").await;
    let step_down = "UPDATE group_members SET role = 'member' WHERE id = $1";

    let mut first = pool.begin().await.unwrap();
    sqlx::query(step_down)
        .bind(alice)
        .execute(&mut *first)
        .await
        .unwrap();
    // Bob's change waits for the group lock that Alice's transaction holds.
    let second = tokio::spawn({
        let pool = pool.clone();
        async move { sqlx::query(step_down).bind(bob).execute(&pool).await }
    });
    tokio::time::sleep(std::time::Duration::from_millis(200)).await;
    assert!(!second.is_finished(), "the second change did not wait");
    first.commit().await.unwrap();

    assert_eq!(
        constraint(second.await.unwrap()),
        "group_members_owner_required"
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn personal_invites_are_single_use_and_stay_in_their_group(pool: PgPool) {
    let trip = group(&pool).await;
    let carol = placeholder(&pool, trip, "Carol").await;
    let other_group = group(&pool).await;
    let insert = "INSERT INTO invites (group_id, token_hash, expires_at, max_uses, placeholder_id)
                  VALUES ($1, $2, now() + interval '1 day', $3, $4)";

    let reusable = sqlx::query(insert)
        .bind(trip)
        .bind([1_u8; 32].as_slice())
        .bind(Some(2))
        .bind(carol)
        .execute(&pool)
        .await;
    assert_eq!(kind(reusable), ErrorKind::CheckViolation);

    let unlimited = sqlx::query(insert)
        .bind(trip)
        .bind([2_u8; 32].as_slice())
        .bind(None::<i32>)
        .bind(carol)
        .execute(&pool)
        .await;
    assert_eq!(kind(unlimited), ErrorKind::CheckViolation);

    let other_groups_placeholder = sqlx::query(insert)
        .bind(other_group)
        .bind([3_u8; 32].as_slice())
        .bind(Some(1))
        .bind(carol)
        .execute(&pool)
        .await;
    assert_eq!(
        kind(other_groups_placeholder),
        ErrorKind::ForeignKeyViolation
    );

    let once = sqlx::query(insert)
        .bind(trip)
        .bind([4_u8; 32].as_slice())
        .bind(Some(1))
        .bind(carol)
        .execute(&pool)
        .await;
    assert!(once.is_ok());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn invites_last_at_most_thirty_days_and_a_thousand_uses(pool: PgPool) {
    let trip = group(&pool).await;
    let insert = "INSERT INTO invites (group_id, token_hash, expires_at, max_uses)
                  VALUES ($1, $2, now() + $3 * interval '1 hour', $4)";
    let attempt = |hash: u8, hours: i32, max_uses: Option<i32>| {
        sqlx::query(insert)
            .bind(trip)
            .bind([hash; 32].to_vec())
            .bind(hours)
            .bind(max_uses)
            .execute(&pool)
    };

    assert_eq!(kind(attempt(1, 0, None).await), ErrorKind::CheckViolation);
    assert_eq!(kind(attempt(2, 721, None).await), ErrorKind::CheckViolation);
    assert_eq!(
        kind(attempt(3, 24, Some(1001)).await),
        ErrorKind::CheckViolation
    );
    assert!(attempt(4, 720, Some(1000)).await.is_ok());
}

async fn custom_category(pool: &PgPool, group_id: Uuid, name: &str) -> Result<Uuid, sqlx::Error> {
    sqlx::query_scalar("INSERT INTO categories (group_id, name) VALUES ($1, $2) RETURNING id")
        .bind(group_id)
        .bind(name)
        .fetch_one(pool)
        .await
}

const DELETE_CATEGORY: &str = "UPDATE categories SET deleted_at = now() WHERE id = $1";
const SET_CATEGORY: &str = "UPDATE expenses SET category_id = $2 WHERE id = $1";

#[sqlx::test(migrator = "MIGRATOR")]
async fn category_names_are_unique_in_a_group_ignoring_case(pool: PgPool) {
    let trip = group(&pool).await;
    let flat = group(&pool).await;
    let fuel = custom_category(&pool, trip, "Fuel").await.unwrap();

    let Err(sqlx::Error::Database(twice)) = custom_category(&pool, trip, "fuel").await else {
        panic!("expected a unique violation");
    };
    assert_eq!(twice.kind(), ErrorKind::UniqueViolation);
    assert_eq!(twice.constraint(), Some("categories_group_id_name_key"));
    assert!(custom_category(&pool, flat, "Fuel").await.is_ok());

    sqlx::query(DELETE_CATEGORY)
        .bind(fuel)
        .execute(&pool)
        .await
        .unwrap();
    assert!(custom_category(&pool, trip, "fuel").await.is_ok());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn expenses_cannot_use_deleted_categories(pool: PgPool) {
    let trip = group(&pool).await;
    let payer = placeholder(&pool, trip, "Alice").await;
    let expense_id = expense(&pool, trip, payer).await;
    let fuel = custom_category(&pool, trip, "Fuel").await.unwrap();
    sqlx::query(DELETE_CATEGORY)
        .bind(fuel)
        .execute(&pool)
        .await
        .unwrap();

    let result = sqlx::query(SET_CATEGORY)
        .bind(expense_id)
        .bind(fuel)
        .execute(&pool)
        .await;
    assert_eq!(kind(result), ErrorKind::ForeignKeyViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_expense_waits_for_its_category_being_deleted(pool: PgPool) {
    let trip = group(&pool).await;
    let payer = placeholder(&pool, trip, "Alice").await;
    let expense_id = expense(&pool, trip, payer).await;
    let fuel = custom_category(&pool, trip, "Fuel").await.unwrap();

    let mut deletion = pool.begin().await.unwrap();
    sqlx::query(DELETE_CATEGORY)
        .bind(fuel)
        .execute(&mut *deletion)
        .await
        .unwrap();
    // The check waits for the lock that the deletion holds on the category.
    let saving = tokio::spawn({
        let pool = pool.clone();
        async move {
            sqlx::query(SET_CATEGORY)
                .bind(expense_id)
                .bind(fuel)
                .execute(&pool)
                .await
        }
    });
    tokio::time::sleep(std::time::Duration::from_millis(200)).await;
    assert!(!saving.is_finished(), "the expense did not wait");
    deletion.commit().await.unwrap();

    assert_eq!(kind(saving.await.unwrap()), ErrorKind::ForeignKeyViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_expense_that_keeps_its_category_does_not_wait_for_the_deletion(pool: PgPool) {
    let trip = group(&pool).await;
    let payer = placeholder(&pool, trip, "Alice").await;
    let expense_id = expense(&pool, trip, payer).await;
    let fuel = custom_category(&pool, trip, "Fuel").await.unwrap();
    sqlx::query(SET_CATEGORY)
        .bind(expense_id)
        .bind(fuel)
        .execute(&pool)
        .await
        .unwrap();

    let mut deletion = pool.begin().await.unwrap();
    sqlx::query(DELETE_CATEGORY)
        .bind(fuel)
        .execute(&mut *deletion)
        .await
        .unwrap();
    // Waiting here for the category while holding the expense would
    // deadlock with the deletion clearing the expense below.
    let edit = tokio::time::timeout(
        std::time::Duration::from_secs(2),
        sqlx::query("UPDATE expenses SET title = 'Petrol', category_id = $2 WHERE id = $1")
            .bind(expense_id)
            .bind(fuel)
            .execute(&pool),
    )
    .await;
    assert!(edit.expect("the edit waited for the deletion").is_ok());
    sqlx::query("UPDATE expenses SET category_id = NULL WHERE category_id = $1")
        .bind(fuel)
        .execute(&mut *deletion)
        .await
        .unwrap();
    deletion.commit().await.unwrap();

    let category: Option<Uuid> =
        sqlx::query_scalar("SELECT category_id FROM expenses WHERE id = $1")
            .bind(expense_id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(category, None);
}

async fn ecb_rate(pool: &PgPool, currency: &str, per_euro: &str) -> Result<(), sqlx::Error> {
    sqlx::query(
        "INSERT INTO ecb_rates (currency, day, per_euro) VALUES ($1, '2026-10-30', $2::numeric)",
    )
    .bind(currency)
    .bind(per_euro)
    .execute(pool)
    .await
    .map(|_| ())
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn ecb_rates_are_per_euro_and_within_the_limits_of_rates(pool: PgPool) {
    ecb_rate(&pool, "USD", "1.1172").await.unwrap();
    ecb_rate(&pool, "IDR", "9999999999.9999999999")
        .await
        .unwrap();
    for (currency, per_euro) in [
        ("EUR", "1"),
        ("usd", "1.1"),
        ("JPY", "0"),
        ("JPY", "-175.68"),
        ("JPY", "10000000000"),
        ("JPY", "0.00000000001"),
    ] {
        assert_eq!(
            kind(ecb_rate(&pool, currency, per_euro).await),
            ErrorKind::CheckViolation,
            "{currency} {per_euro}"
        );
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_ecb_rate_exists_once_per_currency_and_day(pool: PgPool) {
    ecb_rate(&pool, "USD", "1.1172").await.unwrap();
    assert_eq!(
        kind(ecb_rate(&pool, "USD", "1.12").await),
        ErrorKind::UniqueViolation
    );
}

/// The expenses and payments `change_log` names for the group, with the
/// transaction as text.
async fn logged(pool: &PgPool, group_id: Uuid) -> Vec<(String, String, Uuid)> {
    sqlx::query_as(
        "SELECT tx::text, entity, entity_id FROM change_log WHERE group_id = $1
         ORDER BY tx, entity, entity_id",
    )
    .bind(group_id)
    .fetch_all(pool)
    .await
    .unwrap()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn every_change_of_an_expense_is_logged_once_per_transaction(pool: PgPool) {
    let group_id = group(&pool).await;
    let payer = placeholder(&pool, group_id, "Anna").await;
    let id = expense(&pool, group_id, payer).await;
    let mut transaction = pool.begin().await.unwrap();
    for title in ["Lunch", "Brunch"] {
        sqlx::query("UPDATE expenses SET title = $2, version = version + 1 WHERE id = $1")
            .bind(id)
            .bind(title)
            .execute(&mut *transaction)
            .await
            .unwrap();
    }
    transaction.commit().await.unwrap();
    sqlx::query("UPDATE expenses SET deleted_at = now(), version = version + 1 WHERE id = $1")
        .bind(id)
        .execute(&pool)
        .await
        .unwrap();

    let logged = logged(&pool, group_id).await;
    assert_eq!(logged.len(), 3);
    assert!(
        logged
            .iter()
            .all(|(_, entity, entity_id)| entity == "expense" && *entity_id == id)
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn payments_are_logged_and_other_rows_are_not(pool: PgPool) {
    let group_id = group(&pool).await;
    let from = placeholder(&pool, group_id, "Anna").await;
    let to = placeholder(&pool, group_id, "Ben").await;
    sqlx::query("UPDATE groups SET name = 'Rome' WHERE id = $1")
        .bind(group_id)
        .execute(&pool)
        .await
        .unwrap();
    let id: Uuid = sqlx::query_scalar(
        "INSERT INTO settlements (group_id, from_member_id, to_member_id, amount, currency,
                                  base_amount, settled_on)
         VALUES ($1, $2, $3, 2000, 'EUR', 2000, '2026-10-30') RETURNING id",
    )
    .bind(group_id)
    .bind(from)
    .bind(to)
    .fetch_one(&pool)
    .await
    .unwrap();

    let logged = logged(&pool, group_id).await;
    assert_eq!(logged.len(), 1);
    assert_eq!((logged[0].1.as_str(), logged[0].2), ("payment", id));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_change_log_names_only_expenses_and_payments(pool: PgPool) {
    let group_id = group(&pool).await;
    let result = sqlx::query(
        "INSERT INTO change_log (group_id, entity, entity_id) VALUES ($1, 'category', $1)",
    )
    .bind(group_id)
    .execute(&pool)
    .await;
    assert_eq!(kind(result), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_mutation_is_processed_once_per_user(pool: PgPool) {
    let anna = user(&pool, "anna").await;
    let ben = user(&pool, "ben").await;
    let mutation = Uuid::from_u128(0x0190_0000_0000_7000_8000_0000_0000_0001);
    let insert = |user_id: Uuid| {
        sqlx::query("INSERT INTO processed_mutations (user_id, mutation_id) VALUES ($1, $2)")
            .bind(user_id)
            .bind(mutation)
            .execute(&pool)
    };
    insert(anna).await.unwrap();
    insert(ben).await.unwrap();
    assert_eq!(kind(insert(anna).await), ErrorKind::UniqueViolation);
}

/// Stores a receipt row of the expense; returns the result.
async fn receipt(
    pool: &PgPool,
    group_id: Uuid,
    expense_id: Uuid,
    media_type: &str,
    size: i64,
    key: &str,
) -> Result<Uuid, sqlx::Error> {
    sqlx::query_scalar(
        "INSERT INTO receipts (group_id, expense_id, media_type, size, sha256, storage_key)
         VALUES ($1, $2, $3, $4, sha256('x'), $5) RETURNING id",
    )
    .bind(group_id)
    .bind(expense_id)
    .bind(media_type)
    .bind(size)
    .bind(key)
    .fetch_one(pool)
    .await
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn receipts_belong_to_an_expense_of_their_group(pool: PgPool) {
    let trip = group(&pool).await;
    let flat = group(&pool).await;
    let payer = placeholder(&pool, trip, "Anna").await;
    let dinner = expense(&pool, trip, payer).await;
    let id = receipt(&pool, trip, dinner, "image/jpeg", 2000, "a")
        .await
        .unwrap();
    assert_eq!(
        kind(receipt(&pool, flat, dinner, "image/jpeg", 2000, "b").await),
        ErrorKind::ForeignKeyViolation
    );
    let logged = logged(&pool, trip).await;
    assert!(
        logged
            .iter()
            .any(|(_, entity, entity_id)| entity == "receipt" && *entity_id == id)
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn receipts_are_known_files_of_a_limited_size(pool: PgPool) {
    let trip = group(&pool).await;
    let payer = placeholder(&pool, trip, "Anna").await;
    let dinner = expense(&pool, trip, payer).await;
    for (media_type, size) in [
        ("text/html", 10),
        ("image/png", 0),
        ("image/png", 104_857_601),
    ] {
        assert_eq!(
            kind(receipt(&pool, trip, dinner, media_type, size, media_type).await),
            ErrorKind::CheckViolation,
            "{media_type} {size}"
        );
    }
    receipt(&pool, trip, dinner, "application/pdf", 104_857_600, "a")
        .await
        .unwrap();
    assert_eq!(
        kind(receipt(&pool, trip, dinner, "image/png", 10, "a").await),
        ErrorKind::UniqueViolation
    );
}

async fn device(
    pool: &PgPool,
    user_id: Uuid,
    transport: &str,
    token: &str,
    keys: Option<(Vec<u8>, Vec<u8>)>,
) -> Result<sqlx::postgres::PgQueryResult, sqlx::Error> {
    let (p256dh, auth) = keys.unzip();
    sqlx::query(
        "INSERT INTO devices (id, user_id, transport, token, web_push_p256dh, web_push_auth)
         VALUES (uuidv7(), $1, $2, $3, $4, $5)",
    )
    .bind(user_id)
    .bind(transport)
    .bind(token)
    .bind(p256dh)
    .bind(auth)
    .execute(pool)
    .await
}

fn web_push_keys() -> (Vec<u8>, Vec<u8>) {
    (vec![4; 65], vec![0; 16])
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn devices_have_a_known_transport_and_one_token(pool: PgPool) {
    let alice = user(&pool, "alice").await;
    let bob = user(&pool, "bob").await;
    for (transport, token) in [("fcm", ""), ("gcm", "a"), ("fcm", &"a".repeat(2049))] {
        assert_eq!(
            kind(device(&pool, alice, transport, token, None).await),
            ErrorKind::CheckViolation,
            "{transport} {}",
            token.len()
        );
    }
    device(&pool, alice, "fcm", "a", None).await.unwrap();
    device(&pool, alice, "apns_sandbox", "b", None)
        .await
        .unwrap();
    assert_eq!(
        kind(device(&pool, bob, "apns", "a", None).await),
        ErrorKind::UniqueViolation
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn only_unifiedpush_devices_have_web_push_keys(pool: PgPool) {
    let alice = user(&pool, "alice").await;
    let endpoint = "https://push.example/up/abc";
    for (transport, keys) in [
        ("unifiedpush", None),
        ("unifiedpush", Some((vec![4; 65], vec![]))),
        ("unifiedpush", Some((vec![4; 64], vec![0; 16]))),
        ("unifiedpush", Some((vec![4; 65], vec![0; 15]))),
        ("fcm", Some(web_push_keys())),
    ] {
        assert_eq!(
            kind(device(&pool, alice, transport, endpoint, keys).await),
            ErrorKind::CheckViolation,
            "{transport}"
        );
    }
    device(&pool, alice, "unifiedpush", endpoint, Some(web_push_keys()))
        .await
        .unwrap();
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn devices_go_with_their_user(pool: PgPool) {
    let alice = user(&pool, "alice").await;
    device(&pool, alice, "fcm", "a", None).await.unwrap();
    sqlx::query("DELETE FROM users WHERE id = $1")
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
    let left: i64 = sqlx::query_scalar("SELECT count(*) FROM devices")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(left, 0);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_mute_only_their_own_group(pool: PgPool) {
    let trip = group(&pool).await;
    let flat = group(&pool).await;
    let anna = placeholder(&pool, trip, "Anna").await;
    let mute = |group_id: Uuid| {
        sqlx::query("INSERT INTO muted_groups (group_id, member_id) VALUES ($1, $2)")
            .bind(group_id)
            .bind(anna)
            .execute(&pool)
    };
    assert_eq!(kind(mute(flat).await), ErrorKind::ForeignKeyViolation);
    mute(trip).await.unwrap();
    assert_eq!(kind(mute(trip).await), ErrorKind::UniqueViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn removing_a_member_unmutes_the_group(pool: PgPool) {
    let trip = group(&pool).await;
    let anna = placeholder(&pool, trip, "Anna").await;
    let bert = placeholder(&pool, trip, "Bert").await;
    for member in [anna, bert] {
        sqlx::query("INSERT INTO muted_groups (group_id, member_id) VALUES ($1, $2)")
            .bind(trip)
            .bind(member)
            .execute(&pool)
            .await
            .unwrap();
    }
    sqlx::query("UPDATE group_members SET deleted_at = now() WHERE id = $1")
        .bind(anna)
        .execute(&pool)
        .await
        .unwrap();
    let muted: Vec<Uuid> = sqlx::query_scalar("SELECT member_id FROM muted_groups")
        .fetch_all(&pool)
        .await
        .unwrap();
    assert_eq!(muted, [bert]);
}

/// What `change_log` says happened to each expense or payment of the
/// group, and who did it, in the order of the transactions.
async fn events(pool: &PgPool, group_id: Uuid) -> Vec<(Option<String>, Option<Uuid>)> {
    sqlx::query_as("SELECT event, actor FROM change_log WHERE group_id = $1 ORDER BY tx")
        .bind(group_id)
        .fetch_all(pool)
        .await
        .unwrap()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_change_log_says_what_happened_and_who_did_it(pool: PgPool) {
    let (alice, bob) = (user(&pool, "alice").await, user(&pool, "bob").await);
    let group_id = group(&pool).await;
    let payer = placeholder(&pool, group_id, "Anna").await;
    let id = expense(&pool, group_id, payer).await;
    sqlx::query("UPDATE expenses SET created_by = $2 WHERE id = $1")
        .bind(id)
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query("UPDATE expenses SET title = 'Lunch', updated_by = $2 WHERE id = $1")
        .bind(id)
        .bind(bob)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query("UPDATE expenses SET deleted_at = now(), updated_by = $2 WHERE id = $1")
        .bind(id)
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();

    let created = Some("created".to_owned());
    let changed = Some("changed".to_owned());
    let deleted = Some("deleted".to_owned());
    // The insert had no creator; setting only the creator is no change
    // (ADR 0004: deleted users are taken off rows this way).
    assert_eq!(
        events(&pool, group_id).await,
        [
            (created, None),
            (changed, Some(bob)),
            (deleted, Some(alice)),
        ]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_a_category_changes_its_expenses_without_an_event(pool: PgPool) {
    let group_id = group(&pool).await;
    let payer = placeholder(&pool, group_id, "Anna").await;
    let (first, second) = (
        expense(&pool, group_id, payer).await,
        expense(&pool, group_id, payer).await,
    );
    let food = custom_category(&pool, group_id, "Food").await.unwrap();
    for id in [first, second] {
        sqlx::query(SET_CATEGORY)
            .bind(id)
            .bind(food)
            .execute(&pool)
            .await
            .unwrap();
    }
    // Taking the category off one expense is a change someone made.
    sqlx::query(SET_CATEGORY)
        .bind(first)
        .bind(None::<Uuid>)
        .execute(&pool)
        .await
        .unwrap();
    let mut transaction = pool.begin().await.unwrap();
    sqlx::query(DELETE_CATEGORY)
        .bind(food)
        .execute(&mut *transaction)
        .await
        .unwrap();
    sqlx::query("UPDATE expenses SET category_id = NULL WHERE category_id = $1")
        .bind(food)
        .execute(&mut *transaction)
        .await
        .unwrap();
    transaction.commit().await.unwrap();

    let events: Vec<Option<String>> = events(&pool, group_id)
        .await
        .into_iter()
        .map(|(event, _)| event)
        .collect();
    let (created, changed) = (Some("created".to_owned()), Some("changed".to_owned()));
    assert_eq!(
        events,
        [
            created.clone(),
            created,
            changed.clone(),
            changed.clone(),
            changed,
            None
        ]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn change_log_events_are_known(pool: PgPool) {
    let group_id = group(&pool).await;
    let result = sqlx::query(
        "INSERT INTO change_log (group_id, entity, entity_id, event)
         VALUES ($1, 'expense', $1, 'moved')",
    )
    .bind(group_id)
    .execute(&pool)
    .await;
    assert_eq!(kind(result), ErrorKind::CheckViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn there_is_one_notification_cursor_and_one_vapid_key(pool: PgPool) {
    let cursors: i64 = sqlx::query_scalar("SELECT count(*) FROM notification_cursor")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(cursors, 1);
    let another_cursor = sqlx::query("INSERT INTO notification_cursor (tx) VALUES ('1')")
        .execute(&pool)
        .await;
    assert_eq!(kind(another_cursor), ErrorKind::UniqueViolation);
    let false_id = sqlx::query("INSERT INTO notification_cursor (id, tx) VALUES (false, '1')")
        .execute(&pool)
        .await;
    assert_eq!(kind(false_id), ErrorKind::CheckViolation);

    let key = |bytes: Vec<u8>| {
        sqlx::query("INSERT INTO vapid_key (private_key) VALUES ($1)")
            .bind(bytes)
            .execute(&pool)
    };
    assert_eq!(kind(key(Vec::new()).await), ErrorKind::CheckViolation);
    key(vec![1; 138]).await.unwrap();
    assert_eq!(kind(key(vec![2; 138]).await), ErrorKind::UniqueViolation);
}

/// The visible activities of a group, oldest first: entity, event, actor
/// and snapshot.
async fn activities(
    pool: &PgPool,
    group_id: Uuid,
) -> Vec<(String, String, Option<Uuid>, serde_json::Value)> {
    sqlx::query_as(
        "SELECT entity, event, actor, snapshot FROM activities
         WHERE group_id = $1 AND event IS NOT NULL ORDER BY id",
    )
    .bind(group_id)
    .fetch_all(pool)
    .await
    .unwrap()
}

/// A group that `user_id` creates with themselves as owner, in one
/// transaction like the server; returns the group and the owner.
async fn created_group(pool: &PgPool, user_id: Uuid) -> (Uuid, Uuid) {
    let mut transaction = pool.begin().await.unwrap();
    let group_id: Uuid = sqlx::query_scalar(
        "INSERT INTO groups (name, base_currency, created_by, updated_by)
         VALUES ('Trip', 'EUR', $1, $1) RETURNING id",
    )
    .bind(user_id)
    .fetch_one(&mut *transaction)
    .await
    .unwrap();
    let owner: Uuid = sqlx::query_scalar(
        "INSERT INTO group_members (group_id, user_id, role, created_by, updated_by)
         VALUES ($1, $2, 'owner', $2, $2) RETURNING id",
    )
    .bind(group_id)
    .bind(user_id)
    .fetch_one(&mut *transaction)
    .await
    .unwrap();
    transaction.commit().await.unwrap();
    (group_id, owner)
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn activities_log_who_changed_an_expense_with_its_final_state(pool: PgPool) {
    let user_id = user(&pool, "anna").await;
    let (group_id, anna) = created_group(&pool, user_id).await;
    let ben = placeholder(&pool, group_id, "Ben").await;

    // The expense, its payer and its shares, as the server writes them.
    let mut transaction = pool.begin().await.unwrap();
    let id: Uuid = sqlx::query_scalar(
        "INSERT INTO expenses (group_id, title, spent_on, amount, currency, base_amount,
                               split_method, created_by, updated_by)
         VALUES ($1, 'Dinner', '2026-10-29', 9000, 'EUR', 9000, 'equal', $2, $2)
         RETURNING id",
    )
    .bind(group_id)
    .bind(user_id)
    .fetch_one(&mut *transaction)
    .await
    .unwrap();
    sqlx::query(PAYER)
        .bind(group_id)
        .bind(id)
        .bind(anna)
        .bind(9000_i64)
        .execute(&mut *transaction)
        .await
        .unwrap();
    for member in [anna, ben] {
        sqlx::query(
            "INSERT INTO expense_shares (group_id, expense_id, member_id, amount, base_amount)
             VALUES ($1, $2, $3, 4500, 4500)",
        )
        .bind(group_id)
        .bind(id)
        .bind(member)
        .execute(&mut *transaction)
        .await
        .unwrap();
    }
    transaction.commit().await.unwrap();

    sqlx::query(
        "UPDATE expenses SET amount = 8000, base_amount = 8000, version = version + 1,
                             updated_by = $2 WHERE id = $1",
    )
    .bind(id)
    .bind(user_id)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query(
        "UPDATE expenses SET deleted_at = now(), version = version + 1, updated_by = $2
         WHERE id = $1",
    )
    .bind(id)
    .bind(user_id)
    .execute(&pool)
    .await
    .unwrap();

    let logged = activities(&pool, group_id).await;
    let events: Vec<_> = logged
        .iter()
        .map(|(entity, event, _, _)| (entity.as_str(), event.as_str()))
        .collect();
    // The owner joining is part of creating the group.
    assert_eq!(
        events,
        [
            ("group", "created"),
            ("member", "added"),
            ("expense", "created"),
            ("expense", "changed"),
            ("expense", "deleted"),
        ]
    );
    assert_eq!(logged[0].2, Some(anna));
    // A placeholder added without a user has no actor.
    assert_eq!(logged[1].2, None);
    assert_eq!(logged[2].2, Some(anna));

    let created = &logged[2].3;
    assert_eq!(created["title"], "Dinner");
    assert_eq!(created["amount"], 9000);
    assert_eq!(created["payers"].as_array().unwrap().len(), 1);
    assert_eq!(created["shares"].as_array().unwrap().len(), 2);
    assert_eq!(logged[3].3["amount"], 8000);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn one_transaction_logs_an_object_once_with_its_first_event(pool: PgPool) {
    let group_id = group(&pool).await;
    let mut transaction = pool.begin().await.unwrap();
    let id = custom_category(&pool, group_id, "Fuel").await.unwrap();
    for name in ["Petrol", "Diesel"] {
        sqlx::query("UPDATE categories SET name = $2 WHERE id = $1")
            .bind(id)
            .bind(name)
            .execute(&mut *transaction)
            .await
            .unwrap();
    }
    transaction.commit().await.unwrap();

    let logged: Vec<_> = activities(&pool, group_id)
        .await
        .into_iter()
        .filter(|(entity, ..)| entity == "category")
        .collect();
    assert_eq!(logged.len(), 2);
    assert_eq!(
        (logged[0].1.as_str(), &logged[0].3["name"]),
        ("created", &"Fuel".into())
    );
    assert_eq!(
        (logged[1].1.as_str(), &logged[1].3["name"]),
        ("changed", &"Diesel".into())
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_deleted_category_leaves_its_expenses_with_a_hidden_activity(pool: PgPool) {
    let group_id = group(&pool).await;
    let anna = placeholder(&pool, group_id, "Anna").await;
    let category = custom_category(&pool, group_id, "Fuel").await.unwrap();
    let id = expense(&pool, group_id, anna).await;
    sqlx::query(SET_CATEGORY)
        .bind(id)
        .bind(category)
        .execute(&pool)
        .await
        .unwrap();
    let mut transaction = pool.begin().await.unwrap();
    sqlx::query(DELETE_CATEGORY)
        .bind(category)
        .execute(&mut *transaction)
        .await
        .unwrap();
    sqlx::query("UPDATE expenses SET category_id = NULL WHERE category_id = $1")
        .bind(category)
        .execute(&mut *transaction)
        .await
        .unwrap();
    transaction.commit().await.unwrap();

    let visible: Vec<_> = activities(&pool, group_id)
        .await
        .into_iter()
        .map(|(entity, event, _, _)| (entity, event))
        .collect();
    assert_eq!(
        visible.last().unwrap(),
        &("category".into(), "deleted".into())
    );
    // The expense's last snapshot has no category, but no event either.
    let (event, snapshot): (Option<String>, serde_json::Value) = sqlx::query_as(
        "SELECT event, snapshot FROM activities WHERE entity_id = $1 ORDER BY id DESC LIMIT 1",
    )
    .bind(id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(event, None);
    assert_eq!(snapshot["category_id"], serde_json::Value::Null);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_join_leave_come_back_and_are_removed(pool: PgPool) {
    let anna_user = user(&pool, "anna").await;
    let ben_user = user(&pool, "ben").await;
    let (group_id, anna) = created_group(&pool, anna_user).await;
    let ben = placeholder(&pool, group_id, "Ben").await;
    let set_member = |sql: &'static str, user_id: Uuid| {
        sqlx::query(sql)
            .bind(ben)
            .bind(ben_user)
            .bind(user_id)
            .execute(&pool)
    };
    // Ben takes over his placeholder, leaves, comes back and is removed.
    set_member(
        "UPDATE group_members SET user_id = $2, display_name = NULL, updated_by = $3
         WHERE id = $1",
        ben_user,
    )
    .await
    .unwrap();
    set_member(
        "UPDATE group_members SET deleted_at = now(), updated_by = $3 WHERE id = $1 AND $2 = $2",
        ben_user,
    )
    .await
    .unwrap();
    set_member(
        "UPDATE group_members SET deleted_at = NULL, updated_by = $3 WHERE id = $1 AND $2 = $2",
        ben_user,
    )
    .await
    .unwrap();
    set_member(
        "UPDATE group_members SET deleted_at = now(), updated_by = $3 WHERE id = $1 AND $2 = $2",
        anna_user,
    )
    .await
    .unwrap();

    let logged = activities(&pool, group_id).await;
    let members: Vec<_> = logged
        .iter()
        .filter(|(entity, ..)| entity == "member")
        .map(|(_, event, actor, snapshot)| (event.as_str(), *actor, snapshot["name"].clone()))
        .collect();
    assert_eq!(
        members,
        [
            ("added", None, "Ben".into()),
            ("joined", Some(ben), "Test".into()),
            ("left", Some(ben), "Test".into()),
            ("joined", Some(ben), "Test".into()),
            ("removed", Some(anna), "Test".into()),
        ]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn activities_name_known_entities_events_and_actors_of_their_group(pool: PgPool) {
    let group_id = group(&pool).await;
    let other = group(&pool).await;
    let stranger = placeholder(&pool, other, "Eve").await;
    let insert = |entity: &'static str, event: &'static str, actor: Option<Uuid>| {
        sqlx::query(
            "INSERT INTO activities (group_id, entity, entity_id, event, actor, snapshot)
             VALUES ($1, $2, $1, $3, $4, '{}')",
        )
        .bind(group_id)
        .bind(entity)
        .bind(event)
        .bind(actor)
        .execute(&pool)
    };
    assert_eq!(
        kind(insert("receipt", "created", None).await),
        ErrorKind::CheckViolation
    );
    assert_eq!(
        kind(insert("group", "renamed", None).await),
        ErrorKind::CheckViolation
    );
    assert_eq!(
        kind(insert("group", "changed", Some(stranger)).await),
        ErrorKind::ForeignKeyViolation
    );
    insert("group", "changed", None).await.unwrap();
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn activities_take_the_agent_from_the_transaction(pool: PgPool) {
    let group_id = group(&pool).await;
    // Inserts an activity with the transaction's agent settings and the
    // given name of its own; returns what was stored.
    let insert = |agent: &'static str, setting: String, name: Option<&'static str>| {
        let pool = pool.clone();
        async move {
            let mut transaction = pool.begin().await?;
            sqlx::query(
                "SELECT set_config('schplitt.agent', $1, true),
                        set_config('schplitt.agent_name', $2, true)",
            )
            .bind(agent)
            .bind(setting)
            .execute(&mut *transaction)
            .await?;
            let stored: (Option<String>, Option<String>) = sqlx::query_as(
                "INSERT INTO activities (group_id, entity, entity_id, event, snapshot, agent_name)
                 VALUES ($1, 'group', $1, 'changed', '{}', $2)
                 RETURNING agent, agent_name",
            )
            .bind(group_id)
            .bind(name)
            .fetch_one(&mut *transaction)
            .await?;
            transaction.commit().await?;
            Ok::<_, sqlx::Error>(stored)
        }
    };
    assert_eq!(
        insert("app", "Claude".into(), None).await.unwrap(),
        (Some("app".into()), Some("Claude".into()))
    );
    assert_eq!(
        insert("key", String::new(), None).await.unwrap(),
        (Some("key".into()), None)
    );
    assert_eq!(insert("", String::new(), None).await.unwrap(), (None, None));
    assert_eq!(
        kind(insert("robot", String::new(), None).await),
        ErrorKind::CheckViolation
    );
    assert_eq!(
        kind(insert("key", String::new(), Some("Ollama")).await),
        ErrorKind::CheckViolation
    );
    assert_eq!(
        kind(insert("app", "x".repeat(201), None).await),
        ErrorKind::CheckViolation
    );
    // Outside such a transaction nothing is marked.
    let unmarked: Option<String> = sqlx::query_scalar(
        "INSERT INTO activities (group_id, entity, entity_id, event, snapshot)
         VALUES ($1, 'group', $1, 'changed', '{}') RETURNING agent",
    )
    .bind(group_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(unmarked, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn saving_the_same_values_again_is_not_logged(pool: PgPool) {
    let group_id = group(&pool).await;
    let id = custom_category(&pool, group_id, "Fuel").await.unwrap();
    for name in ["Fuel", "Petrol", "Petrol"] {
        sqlx::query("UPDATE categories SET name = $2, version = version + 1 WHERE id = $1")
            .bind(id)
            .bind(name)
            .execute(&pool)
            .await
            .unwrap();
    }
    let names: Vec<_> = activities(&pool, group_id)
        .await
        .into_iter()
        .filter(|(entity, ..)| entity == "category")
        .map(|(_, event, _, snapshot)| (event, snapshot["name"].clone()))
        .collect();
    assert_eq!(
        names,
        [
            ("created".into(), "Fuel".into()),
            ("changed".into(), "Petrol".into())
        ]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_deleted_account_leaves_a_placeholder_and_no_news_about_its_entries(pool: PgPool) {
    let anna_user = user(&pool, "anna").await;
    let ben_user = user(&pool, "ben").await;
    let (group_id, anna) = created_group(&pool, anna_user).await;
    let ben: Uuid = sqlx::query_scalar(
        "INSERT INTO group_members (group_id, user_id, created_by, updated_by)
         VALUES ($1, $2, $2, $2) RETURNING id",
    )
    .bind(group_id)
    .bind(ben_user)
    .fetch_one(&pool)
    .await
    .unwrap();
    // Ben records a dinner that Anna paid.
    let dinner = expense(&pool, group_id, anna).await;
    sqlx::query("UPDATE expenses SET created_by = $2, updated_by = $2, version = 2 WHERE id = $1")
        .bind(dinner)
        .bind(ben_user)
        .execute(&pool)
        .await
        .unwrap();
    let logged_before = activities(&pool, group_id).await.len();
    let changes_before = events(&pool, group_id).await.len();

    // Ben deletes his account, as the server does it.
    let mut transaction = pool.begin().await.unwrap();
    sqlx::query(
        "UPDATE group_members m SET display_name = u.display_name, user_id = NULL,
                role = 'member', version = m.version + 1, updated_at = now(), updated_by = $1
         FROM users u WHERE u.id = m.user_id AND m.user_id = $1",
    )
    .bind(ben_user)
    .execute(&mut *transaction)
    .await
    .unwrap();
    sqlx::query("DELETE FROM users WHERE id = $1")
        .bind(ben_user)
        .execute(&mut *transaction)
        .await
        .unwrap();
    transaction.commit().await.unwrap();

    let creator: Option<Uuid> = sqlx::query_scalar("SELECT created_by FROM expenses WHERE id = $1")
        .bind(dinner)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(creator, None);
    assert_eq!(events(&pool, group_id).await.len(), changes_before);
    let logged = activities(&pool, group_id).await;
    let new: Vec<_> = logged[logged_before..]
        .iter()
        .map(|(entity, event, actor, snapshot)| {
            (entity.as_str(), event.as_str(), *actor, snapshot.clone())
        })
        .collect();
    assert_eq!(
        new,
        [(
            "member",
            "account_deleted",
            Some(ben),
            serde_json::json!({"name": "Test", "role": "member", "placeholder": true})
        )]
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn payment_reminders_go_to_another_member_of_the_same_group(pool: PgPool) {
    let trip = group(&pool).await;
    let alice = placeholder(&pool, trip, "Alice").await;
    let bob = placeholder(&pool, trip, "Bob").await;
    let other = group(&pool).await;
    let stranger = placeholder(&pool, other, "Mallory").await;
    let remind =
        "INSERT INTO payment_reminders (group_id, sender_id, member_id) VALUES ($1, $2, $3)";

    let fine = sqlx::query(remind)
        .bind(trip)
        .bind(alice)
        .bind(bob)
        .execute(&pool)
        .await;
    assert!(fine.is_ok());
    let to_self = sqlx::query(remind)
        .bind(trip)
        .bind(alice)
        .bind(alice)
        .execute(&pool)
        .await;
    assert_eq!(kind(to_self), ErrorKind::CheckViolation);
    let to_stranger = sqlx::query(remind)
        .bind(trip)
        .bind(alice)
        .bind(stranger)
        .execute(&pool)
        .await;
    assert_eq!(kind(to_stranger), ErrorKind::ForeignKeyViolation);
    let from_stranger = sqlx::query(remind)
        .bind(trip)
        .bind(stranger)
        .bind(bob)
        .execute(&pool)
        .await;
    assert_eq!(kind(from_stranger), ErrorKind::ForeignKeyViolation);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn payment_details_hold_valid_values_and_go_with_the_user(pool: PgPool) {
    let alice = user(&pool, "alice").await;
    let insert = |paypal: Option<&'static str>,
                  iban: Option<&'static str>,
                  holder: Option<&'static str>,
                  wero: Option<&'static str>| {
        let pool = pool.clone();
        async move {
            sqlx::query(
                "INSERT INTO payment_details (user_id, paypal_me, iban, account_holder, wero)
                 VALUES ($1, $2, $3, $4, $5)
                 ON CONFLICT (user_id) DO UPDATE SET paypal_me = $2, iban = $3,
                     account_holder = $4, wero = $5",
            )
            .bind(alice)
            .bind(paypal)
            .bind(iban)
            .bind(holder)
            .bind(wero)
            .execute(&pool)
            .await
        }
    };

    for invalid in [
        insert(Some("pay.me/x"), None, None, None).await,
        insert(Some("abcdefghijklmnopqrstu"), None, None, None).await,
        insert(None, Some("de89 3704 0044 0532 0130 00"), None, None).await,
        insert(None, Some("DE89"), None, None).await,
        insert(None, None, None, Some("0170 1234567")).await,
        insert(None, None, None, Some("not an address")).await,
        insert(None, None, Some(""), Some("+491701234567")).await,
        // A holder needs an IBAN, and a row at least one way to pay.
        insert(Some("alice"), None, Some("Alice A."), None).await,
        insert(None, None, None, None).await,
    ] {
        assert_eq!(kind(invalid), ErrorKind::CheckViolation);
    }

    insert(
        Some("AliceA1"),
        Some("DE89370400440532013000"),
        Some("Alice Example"),
        Some("+491701234567"),
    )
    .await
    .unwrap();
    insert(None, None, None, Some("alice@example.org"))
        .await
        .unwrap();

    sqlx::query("DELETE FROM users WHERE id = $1")
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
    let left: i64 = sqlx::query_scalar("SELECT count(*) FROM payment_details")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(left, 0);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn unused_agent_clients_are_noted_once_with_a_client_id(pool: PgPool) {
    let insert = "INSERT INTO unused_agent_clients (client_id) VALUES ('spam')";
    sqlx::query(insert).execute(&pool).await.unwrap();
    let twice = sqlx::query(insert).execute(&pool).await;
    assert_eq!(kind(twice), ErrorKind::UniqueViolation);
    let empty = sqlx::query("INSERT INTO unused_agent_clients (client_id) VALUES ('')")
        .execute(&pool)
        .await;
    assert_eq!(kind(empty), ErrorKind::CheckViolation);
}
