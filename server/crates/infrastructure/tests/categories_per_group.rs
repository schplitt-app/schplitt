//! The migration `categories_per_group`: the built-in categories become
//! each group's own, and expenses of older clients that still name them
//! get the group's copy.

use infrastructure::postgres::MIGRATOR;
use sqlx::PgPool;
use sqlx::types::Uuid;

/// The migration that moves the categories into the groups.
const MOVE: i64 = 20_261_220_173_046;

fn built_in(n: u128) -> Uuid {
    Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0000 + n)
}

/// Applies the migrations before `MOVE`, or from it on, as plain SQL.
async fn migrate(pool: &PgPool, from_move: bool) {
    for migration in MIGRATOR.iter() {
        if (migration.version >= MOVE) == from_move {
            // The migrations of this repository, not outside input.
            let sql = sqlx::AssertSqlSafe(migration.sql.as_str().to_owned());
            sqlx::raw_sql(sql).execute(pool).await.unwrap();
        }
    }
}

async fn scalar<T>(pool: &PgPool, sql: &'static str, bind: Uuid) -> T
where
    T: for<'r> sqlx::Decode<'r, sqlx::Postgres> + sqlx::Type<sqlx::Postgres> + Send + Unpin,
{
    sqlx::query_scalar(sql)
        .bind(bind)
        .fetch_one(pool)
        .await
        .unwrap()
}

async fn group_of(pool: &PgPool, owner: &str, locale: &str) -> (Uuid, Uuid) {
    let user: Uuid = sqlx::query_scalar(
        "INSERT INTO users (issuer, subject, display_name, locale)
         VALUES ('https://auth.example', $1, $1, $2) RETURNING id",
    )
    .bind(owner)
    .bind(locale)
    .fetch_one(pool)
    .await
    .unwrap();
    let group: Uuid = sqlx::query_scalar(
        "INSERT INTO groups (name, base_currency, created_by, updated_by)
         VALUES ('Trip', 'EUR', $1, $1) RETURNING id",
    )
    .bind(user)
    .fetch_one(pool)
    .await
    .unwrap();
    sqlx::query("INSERT INTO group_members (group_id, user_id, role) VALUES ($1, $2, 'owner')")
        .bind(group)
        .bind(user)
        .execute(pool)
        .await
        .unwrap();
    (group, user)
}

async fn expense(pool: &PgPool, group: Uuid, category: Option<Uuid>) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO expenses (group_id, title, category_id, spent_on, amount, currency,
                               base_amount, split_method)
         VALUES ($1, 'Lunch', $2, '2026-11-01', 1000, 'EUR', 1000, 'equal') RETURNING id",
    )
    .bind(group)
    .bind(category)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn category_named(pool: &PgPool, group: Uuid, name: &str) -> Uuid {
    sqlx::query_scalar(
        "SELECT id FROM categories WHERE group_id = $1 AND name = $2 AND deleted_at IS NULL",
    )
    .bind(group)
    .bind(name)
    .fetch_one(pool)
    .await
    .unwrap()
}

const VISIBLE_ACTIVITIES: &str =
    "SELECT count(*) FROM activities WHERE group_id = $1 AND event IS NOT NULL";
const NEWS: &str = "SELECT count(*) FROM change_log WHERE group_id = $1 AND event IS NOT NULL";

#[sqlx::test(migrations = false)]
async fn groups_get_copies_in_their_language_and_keep_their_expenses(pool: PgPool) {
    migrate(&pool, false).await;
    let (trip, alice) = group_of(&pool, "alice", "de-AT").await;
    let (flat, _) = group_of(&pool, "bob", "en").await;
    let own_rent: Uuid = sqlx::query_scalar(
        "INSERT INTO categories (group_id, name, created_by) VALUES ($1, 'Miete', $2) RETURNING id",
    )
    .bind(trip)
    .bind(alice)
    .fetch_one(&pool)
    .await
    .unwrap();
    let groceries = expense(&pool, trip, Some(built_in(1))).await;
    let rent = expense(&pool, trip, Some(built_in(8))).await;
    let other = expense(&pool, flat, Some(built_in(0xc))).await;
    let visible: i64 = scalar(&pool, VISIBLE_ACTIVITIES, trip).await;
    let news: i64 = scalar(&pool, NEWS, trip).await;

    migrate(&pool, true).await;

    let names: Vec<(String, Option<String>, Option<Uuid>)> = sqlx::query_as(
        "SELECT name, template, created_by FROM categories
         WHERE group_id = $1 ORDER BY lower(name)",
    )
    .bind(trip)
    .fetch_all(&pool)
    .await
    .unwrap();
    assert_eq!(names.len(), 12);
    assert!(names.iter().any(|(name, ..)| name == "Lebensmittel"));
    // The group's own "Miete" stays and takes the rent, also later.
    assert!(names.contains(&("Miete".into(), Some("rent".into()), Some(alice))));
    let copies = names.iter().filter(|(_, _, creator)| creator.is_none());
    assert!(copies.clone().all(|(_, template, _)| template.is_some()));
    assert_eq!(copies.count(), 11);

    let category_of = "SELECT category_id FROM expenses WHERE id = $1";
    let lebensmittel = category_named(&pool, trip, "Lebensmittel").await;
    assert_eq!(
        scalar::<Uuid>(&pool, category_of, groceries).await,
        lebensmittel
    );
    assert_eq!(scalar::<Uuid>(&pool, category_of, rent).await, own_rent);
    let flat_other = category_named(&pool, flat, "Other").await;
    assert_eq!(scalar::<Uuid>(&pool, category_of, other).await, flat_other);
    // Same version, but the next pull names them.
    assert_eq!(
        scalar::<i64>(
            &pool,
            "SELECT version FROM expenses WHERE id = $1",
            groceries
        )
        .await,
        1
    );
    let logged: i64 = scalar(
        &pool,
        "SELECT count(*) FROM change_log WHERE entity_id = $1 AND event IS NULL",
        groceries,
    )
    .await;
    assert_eq!(logged, 1);
    // Neither notifications nor visible activities.
    assert_eq!(
        scalar::<i64>(&pool, VISIBLE_ACTIVITIES, trip).await,
        visible
    );
    assert_eq!(scalar::<i64>(&pool, NEWS, trip).await, news);

    // Older clients still name the built-in categories.
    let late_rent = expense(&pool, trip, Some(built_in(8))).await;
    assert_eq!(
        scalar::<Uuid>(&pool, category_of, late_rent).await,
        own_rent
    );
    let late = expense(&pool, trip, Some(built_in(1))).await;
    assert_eq!(scalar::<Uuid>(&pool, category_of, late).await, lebensmittel);
    sqlx::query("UPDATE categories SET deleted_at = now() WHERE id = $1")
        .bind(lebensmittel)
        .execute(&pool)
        .await
        .unwrap();
    let gone = expense(&pool, trip, Some(built_in(1))).await;
    assert_eq!(scalar::<Option<Uuid>>(&pool, category_of, gone).await, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn categories_made_with_their_group_are_no_news(pool: PgPool) {
    let (trip, alice) = group_of(&pool, "alice", "de").await;
    sqlx::query("INSERT INTO categories (group_id, name, created_by) VALUES ($1, 'Fuel', $2)")
        .bind(trip)
        .bind(alice)
        .execute(&pool)
        .await
        .unwrap();
    // Another transaction: news.
    assert_eq!(scalar::<i64>(&pool, VISIBLE_ACTIVITIES, trip).await, 3);

    let mut together = pool.begin().await.unwrap();
    let flat: Uuid = sqlx::query_scalar(
        "INSERT INTO groups (name, base_currency, created_by, updated_by)
         VALUES ('Flat', 'EUR', $1, $1) RETURNING id",
    )
    .bind(alice)
    .fetch_one(&mut *together)
    .await
    .unwrap();
    sqlx::query("INSERT INTO categories (group_id, name, template) VALUES ($1, 'Miete', 'rent')")
        .bind(flat)
        .execute(&mut *together)
        .await
        .unwrap();
    together.commit().await.unwrap();
    assert_eq!(scalar::<i64>(&pool, VISIBLE_ACTIVITIES, flat).await, 1);
}
