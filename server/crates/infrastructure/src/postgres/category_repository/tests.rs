//! `PgCategoryRepository` against `PostgreSQL`.

use application::ports::{GroupRepository, NewGroup, NewUser, UserRepository};
use domain::{Currency, GroupPermissions, Name, User};

use super::*;
use crate::postgres::{MIGRATOR, PgGroupRepository, PgUserRepository};

async fn user(pool: &PgPool, subject: &str, name: &str) -> User {
    PgUserRepository::new(pool.clone())
        .upsert_by_identity(&NewUser {
            issuer: "https://auth.example".to_owned(),
            subject: subject.to_owned(),
            display_name: name.to_owned(),
            email: None,
            locale: "en".to_owned(),
            approved: true,
        })
        .await
        .unwrap()
        .unwrap()
        .user
}

/// Alice's group "Trip".
struct Trip {
    groups: PgGroupRepository,
    categories: PgCategoryRepository,
    id: GroupId,
    alice: User,
    alice_member: MemberId,
}

async fn trip(pool: &PgPool) -> Trip {
    let groups = PgGroupRepository::new(pool.clone());
    let alice = user(pool, "alice", "Alice").await;
    let created = groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Trip").unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions: GroupPermissions::default(),
            },
            &alice,
        )
        .await
        .unwrap();
    Trip {
        groups,
        categories: PgCategoryRepository::new(pool.clone()),
        id: created.group.id,
        alice_member: created.members[0].id,
        alice,
    }
}

fn name(name: &str) -> CategoryName {
    CategoryName::parse(name).unwrap()
}

impl Trip {
    async fn add(&self, category: &str) -> Category {
        self.categories
            .add(self.id, None, &name(category), None, self.alice.id)
            .await
            .unwrap()
    }
}

const INSERT_EXPENSE: &str = "
    INSERT INTO expenses (group_id, title, category_id, spent_on, amount, currency,
                          base_amount, split_method)
    VALUES ($1, 'Fuel', $2, '2026-11-01', 6000, 'EUR', 6000, 'equal')
    RETURNING id";

const EXPENSE_CATEGORY: &str = "SELECT category_id, version FROM expenses WHERE id = $1";

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_built_in_categories_then_the_groups_own_by_name(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.add("Tolls").await;
    trip.add("fuel").await;

    let categories = trip.categories.list(trip.id).await.unwrap();
    assert_eq!(categories.len(), 14);
    assert_eq!(
        categories[0].kind,
        CategoryKind::BuiltIn {
            key: "groceries".to_owned()
        }
    );
    assert!(categories[..12].iter().all(Category::is_built_in));
    assert!(categories[..12].iter().all(|c| c.created_by.is_none()));
    assert_eq!(
        categories[12].kind,
        CategoryKind::Custom {
            name: name("fuel"),
            icon: None
        }
    );
    assert_eq!(
        categories[13].kind,
        CategoryKind::Custom {
            name: name("Tolls"),
            icon: None
        }
    );
    assert_eq!(categories[13].created_by, Some(trip.alice_member));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn groups_only_see_their_own_categories(pool: PgPool) {
    let trip = trip(&pool).await;
    let fuel = trip.add("Fuel").await;
    let flat = trip
        .groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Flat").unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions: GroupPermissions::default(),
            },
            &trip.alice,
        )
        .await
        .unwrap()
        .group
        .id;

    assert_eq!(trip.categories.list(flat).await.unwrap().len(), 12);
    assert_eq!(trip.categories.find(flat, fuel.id).await.unwrap(), None);
    let renamed = trip
        .categories
        .rename(flat, fuel.id, 1, &name("Petrol"), None, trip.alice.id)
        .await;
    assert!(matches!(renamed, Err(WriteError::NotFound)));
    // The same name is free in another group.
    assert!(
        trip.categories
            .add(flat, None, &name("Fuel"), None, trip.alice.id)
            .await
            .is_ok()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn names_differ_in_more_than_case(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.add("Fuel").await;
    let tolls = trip.add("Tolls").await;

    let added = trip
        .categories
        .add(trip.id, None, &name("FUEL"), None, trip.alice.id)
        .await;
    assert!(matches!(added, Err(WriteError::CategoryNameTaken)));
    let renamed = trip
        .categories
        .rename(trip.id, tolls.id, 1, &name("fuel"), None, trip.alice.id)
        .await;
    assert!(matches!(renamed, Err(WriteError::CategoryNameTaken)));
    // A category may change the case of its own name.
    let renamed = trip
        .categories
        .rename(trip.id, tolls.id, 1, &name("TOLLS"), None, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(renamed.version, 2);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn writes_check_the_version(pool: PgPool) {
    let trip = trip(&pool).await;
    let fuel = trip.add("Fuel").await;

    let outdated = trip
        .categories
        .rename(trip.id, fuel.id, 2, &name("Petrol"), None, trip.alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    let outdated = trip
        .categories
        .delete(trip.id, fuel.id, 2, trip.alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    // Built-in categories belong to no group, so writes do not find them.
    let built_in = trip.categories.list(trip.id).await.unwrap()[0].id;
    let renamed = trip
        .categories
        .rename(trip.id, built_in, 1, &name("Food"), None, trip.alice.id)
        .await;
    assert!(matches!(renamed, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_a_category_clears_it_from_its_expenses(pool: PgPool) {
    let trip = trip(&pool).await;
    let fuel = trip.add("Fuel").await;
    let expense: Uuid = sqlx::query_scalar(INSERT_EXPENSE)
        .bind(trip.id.as_uuid())
        .bind(fuel.id.as_uuid())
        .fetch_one(&pool)
        .await
        .unwrap();

    trip.categories
        .delete(trip.id, fuel.id, 1, trip.alice.id)
        .await
        .unwrap();

    let (category, version): (Option<Uuid>, i64) = sqlx::query_as(EXPENSE_CATEGORY)
        .bind(expense)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!((category, version), (None, 2));
    assert_eq!(trip.categories.find(trip.id, fuel.id).await.unwrap(), None);
    assert_eq!(trip.categories.list(trip.id).await.unwrap().len(), 12);
    let again = trip
        .categories
        .delete(trip.id, fuel.id, 2, trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_waits_for_an_expense_being_saved_and_clears_it(pool: PgPool) {
    let trip = trip(&pool).await;
    let fuel = trip.add("Fuel").await;

    let mut saving = pool.begin().await.unwrap();
    let expense: Uuid = sqlx::query_scalar(INSERT_EXPENSE)
        .bind(trip.id.as_uuid())
        .bind(fuel.id.as_uuid())
        .fetch_one(&mut *saving)
        .await
        .unwrap();
    // The expense's check holds a lock on the category until it commits.
    let deletion = tokio::spawn({
        let categories = PgCategoryRepository::new(pool.clone());
        let (group, by) = (trip.id, trip.alice.id);
        async move { categories.delete(group, fuel.id, 1, by).await }
    });
    tokio::time::sleep(std::time::Duration::from_millis(200)).await;
    assert!(!deletion.is_finished(), "the deletion did not wait");
    saving.commit().await.unwrap();
    deletion.await.unwrap().unwrap();

    let (category, _): (Option<Uuid>, i64) = sqlx::query_as(EXPENSE_CATEGORY)
        .bind(expense)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(category, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_a_built_in_category_clears_it_in_that_group_only(pool: PgPool) {
    let trip = trip(&pool).await;
    let flat = trip
        .groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Flat").unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions: GroupPermissions::default(),
            },
            &trip.alice,
        )
        .await
        .unwrap()
        .group
        .id;
    let groceries = trip.categories.list(trip.id).await.unwrap()[0].clone();
    let mut expenses = Vec::new();
    for group in [trip.id, flat] {
        let id: Uuid = sqlx::query_scalar(INSERT_EXPENSE)
            .bind(group.as_uuid())
            .bind(groceries.id.as_uuid())
            .fetch_one(&pool)
            .await
            .unwrap();
        expenses.push(id);
    }
    let category_of = async |expense: Uuid| -> (Option<Uuid>, i64) {
        sqlx::query_as(EXPENSE_CATEGORY)
            .bind(expense)
            .fetch_one(&pool)
            .await
            .unwrap()
    };

    // Twice, as from two devices: the second changes nothing.
    for _ in 0..2 {
        trip.categories
            .delete_built_in(trip.id, groceries.id, trip.alice.id)
            .await
            .unwrap();
    }
    assert_eq!(category_of(expenses[0]).await, (None, 2));
    assert_eq!(
        category_of(expenses[1]).await,
        (Some(groceries.id.as_uuid()), 1)
    );
    assert_eq!(trip.categories.list(trip.id).await.unwrap().len(), 11);
    assert_eq!(trip.categories.list(flat).await.unwrap().len(), 12);
    let found = trip.categories.find(trip.id, groceries.id).await.unwrap();
    assert_eq!(found, None);
    let built_in = trip.categories.find_built_in(groceries.id).await.unwrap();
    assert_eq!(built_in, Some(groceries.clone()));

    // New expenses cannot use it until it is back.
    let refused = sqlx::query(INSERT_EXPENSE)
        .bind(trip.id.as_uuid())
        .bind(groceries.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap_err();
    assert_eq!(
        refused.as_database_error().unwrap().kind(),
        sqlx::error::ErrorKind::ForeignKeyViolation
    );
    for _ in 0..2 {
        trip.categories
            .restore_built_in(trip.id, groceries.id, trip.alice.id)
            .await
            .unwrap();
    }
    assert_eq!(
        trip.categories.list(trip.id).await.unwrap()[0],
        groceries.clone()
    );
    assert_eq!(category_of(expenses[0]).await, (None, 2));
    sqlx::query(INSERT_EXPENSE)
        .bind(trip.id.as_uuid())
        .bind(groceries.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleting_a_built_in_category_waits_for_an_expense_being_saved(pool: PgPool) {
    let trip = trip(&pool).await;
    let groceries = trip.categories.list(trip.id).await.unwrap()[0].id;

    let mut saving = pool.begin().await.unwrap();
    let expense: Uuid = sqlx::query_scalar(INSERT_EXPENSE)
        .bind(trip.id.as_uuid())
        .bind(groceries.as_uuid())
        .fetch_one(&mut *saving)
        .await
        .unwrap();
    let deletion = tokio::spawn({
        let categories = PgCategoryRepository::new(pool.clone());
        let (group, by) = (trip.id, trip.alice.id);
        async move { categories.delete_built_in(group, groceries, by).await }
    });
    tokio::time::sleep(std::time::Duration::from_millis(200)).await;
    assert!(!deletion.is_finished(), "the deletion did not wait");
    saving.commit().await.unwrap();
    deletion.await.unwrap().unwrap();

    let (category, _): (Option<Uuid>, i64) = sqlx::query_as(EXPENSE_CATEGORY)
        .bind(expense)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(category, None);
}

/// The other way round: the expense waits for the deletion and is refused.
#[sqlx::test(migrator = "MIGRATOR")]
async fn an_expense_waits_for_the_deletion_of_its_built_in_category(pool: PgPool) {
    let trip = trip(&pool).await;
    let groceries = trip.categories.list(trip.id).await.unwrap()[0].id;

    let mut deleting = pool.begin().await.unwrap();
    for statement in [LOCK_GROUP, DELETE_BUILT_IN] {
        let query = sqlx::query(statement).bind(trip.id.as_uuid());
        let query = if statement == LOCK_GROUP {
            query
        } else {
            query
                .bind(groceries.as_uuid())
                .bind(trip.alice.id.as_uuid())
        };
        query.execute(&mut *deleting).await.unwrap();
    }
    let saving = tokio::spawn({
        let (pool, group) = (pool.clone(), trip.id.as_uuid());
        async move {
            sqlx::query(INSERT_EXPENSE)
                .bind(group)
                .bind(groceries.as_uuid())
                .execute(&pool)
                .await
        }
    });
    tokio::time::sleep(std::time::Duration::from_millis(200)).await;
    assert!(!saving.is_finished(), "the expense did not wait");
    deleting.commit().await.unwrap();
    let refused = saving.await.unwrap().unwrap_err();
    assert_eq!(
        refused.as_database_error().unwrap().kind(),
        sqlx::error::ErrorKind::ForeignKeyViolation
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn creators_stay_known_after_they_leave(pool: PgPool) {
    let trip = trip(&pool).await;
    let bob = user(&pool, "bob", "Bob").await;
    sqlx::query("INSERT INTO group_members (group_id, user_id) VALUES ($1, $2)")
        .bind(trip.id.as_uuid())
        .bind(bob.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();
    let bob_member = trip
        .groups
        .find(trip.id)
        .await
        .unwrap()
        .unwrap()
        .member_of_user(bob.id)
        .unwrap()
        .clone();
    let fuel = trip
        .categories
        .add(trip.id, None, &name("Fuel"), None, bob.id)
        .await
        .unwrap();
    assert_eq!(fuel.created_by, Some(bob_member.id));

    trip.groups
        .remove_member(trip.id, bob_member.id, bob_member.version, bob.id)
        .await
        .unwrap();
    let found = trip
        .categories
        .find(trip.id, fuel.id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(found.created_by, Some(bob_member.id));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_groups_get_no_categories(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    let added = trip
        .categories
        .add(trip.id, None, &name("Fuel"), None, trip.alice.id)
        .await;
    assert!(matches!(added, Err(WriteError::NotFound)));
    let groceries = trip.categories.list(trip.id).await.unwrap()[0].id;
    let deleted = trip
        .categories
        .delete_built_in(trip.id, groceries, trip.alice.id)
        .await;
    assert!(matches!(deleted, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_the_id_a_client_chose_once(pool: PgPool) {
    let trip = trip(&pool).await;
    let id = CategoryId::from_uuid(Uuid::from_u128(0x0190_0000_0000_7000_8000_0000_0000_0001));
    let added = trip
        .categories
        .add(trip.id, Some(id), &name("Fuel"), None, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(added.id, id);
    let again = trip
        .categories
        .add(trip.id, Some(id), &name("Tolls"), None, trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::IdTaken)));
    // A built-in category's ID is taken too.
    let groceries =
        CategoryId::from_uuid(Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0001));
    let built_in = trip
        .categories
        .add(
            trip.id,
            Some(groceries),
            &name("Tolls"),
            None,
            trip.alice.id,
        )
        .await;
    assert!(matches!(built_in, Err(WriteError::IdTaken)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_the_icon_until_another_is_given(pool: PgPool) {
    let trip = trip(&pool).await;
    let ski = CategoryIcon::parse("ski").unwrap();
    let pass = trip
        .categories
        .add(trip.id, None, &name("Ski pass"), Some(&ski), trip.alice.id)
        .await
        .unwrap();
    let icon_of = |category: &Category| match &category.kind {
        CategoryKind::Custom { icon, .. } => icon.clone(),
        CategoryKind::BuiltIn { .. } => panic!("not the group's own"),
    };
    assert_eq!(icon_of(&pass), Some(ski.clone()));
    let renamed = trip
        .categories
        .rename(trip.id, pass.id, 1, &name("Lift pass"), None, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(icon_of(&renamed), Some(ski));
    let tag = CategoryIcon::parse("tag").unwrap();
    let changed = trip
        .categories
        .rename(
            trip.id,
            pass.id,
            2,
            &name("Lift pass"),
            Some(&tag),
            trip.alice.id,
        )
        .await
        .unwrap();
    let listed = trip.categories.list(trip.id).await.unwrap();
    assert_eq!(listed.last(), Some(&changed));
    assert_eq!(icon_of(&changed), Some(tag));
}
