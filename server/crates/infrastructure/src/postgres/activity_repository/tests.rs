//! `PgActivityRepository` against `PostgreSQL`: what the triggers write,
//! read back with the state before each change.

use application::ports::{CategoryRepository, GroupRepository, NewGroup, NewUser, UserRepository};
use domain::{ActivityField, CategoryKind, Currency, GroupPermissions, Name, User, UserId};

use super::*;
use crate::postgres::{MIGRATOR, PgCategoryRepository, PgGroupRepository, PgUserRepository};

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

async fn execute(pool: &PgPool, sql: &'static str, binds: &[Uuid]) {
    let mut query = sqlx::query(sql);
    for bind in binds {
        query = query.bind(*bind);
    }
    query.execute(pool).await.unwrap();
}

/// Alice's group with a placeholder Ben, a category Fuel renamed to
/// Petrol, a dinner Ben paid in that category, then the category deleted
/// and Ben removed. Returns the group, Alice's and Ben's members, the
/// category and the expense.
async fn history(pool: &PgPool) -> (GroupId, Uuid, Uuid, Uuid, Uuid) {
    let alice = user(pool, "alice", "Alice").await;
    let created = PgGroupRepository::new(pool.clone())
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
    let group = created.group.id;
    let (g, a) = (group.as_uuid(), alice.id.as_uuid());
    let ben = Uuid::from_u128(0xb0b);
    let category = Uuid::from_u128(0xf0e1);
    let dinner = Uuid::from_u128(0xd1);
    execute(
        pool,
        "INSERT INTO group_members (id, group_id, display_name, created_by, updated_by)
         VALUES ($1, $2, 'Ben', $3, $3)",
        &[ben, g, a],
    )
    .await;
    execute(
        pool,
        "INSERT INTO categories (id, group_id, name, created_by, updated_by)
         VALUES ($1, $2, 'Fuel', $3, $3)",
        &[category, g, a],
    )
    .await;
    execute(
        pool,
        "WITH e AS (
             INSERT INTO expenses (id, group_id, title, category_id, spent_on, amount, currency,
                                   base_amount, split_method, created_by, updated_by)
             VALUES ($1, $2, 'Dinner', $4, '2026-11-01', 9000, 'EUR', 9000, 'equal', $3, $3)
             RETURNING id)
         INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
         SELECT $2, id, $5, 9000, 9000 FROM e",
        &[dinner, g, a, category, ben],
    )
    .await;
    execute(
        pool,
        "UPDATE categories SET name = 'Petrol', updated_by = $2 WHERE id = $1",
        &[category, a],
    )
    .await;
    execute(
        pool,
        "WITH c AS (UPDATE categories SET deleted_at = now(), updated_by = $2 WHERE id = $1)
         UPDATE expenses SET category_id = NULL, updated_by = $2 WHERE category_id = $1",
        &[category, a],
    )
    .await;
    execute(
        pool,
        "UPDATE group_members SET deleted_at = now(), updated_by = $2 WHERE id = $1",
        &[ben, a],
    )
    .await;
    (
        group,
        created.members[0].id.as_uuid(),
        ben,
        category,
        dinner,
    )
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn reads_the_log_newest_first_with_what_changed(pool: PgPool) {
    let (group, alice, ben, category, dinner) = history(&pool).await;
    let page = PgActivityRepository::new(pool)
        .list(group, None, 50)
        .await
        .unwrap();

    let events: Vec<_> = page.items.iter().map(|a| (a.event, a.object)).collect();
    // The dinner losing its deleted category is hidden.
    assert_eq!(
        events,
        [
            (ActivityEvent::Removed, ben),
            (ActivityEvent::Deleted, category),
            (ActivityEvent::Changed, category),
            (ActivityEvent::Created, dinner),
            (ActivityEvent::Created, category),
            (ActivityEvent::Added, ben),
            (ActivityEvent::Created, group.as_uuid()),
        ]
    );
    assert!(
        page.items
            .iter()
            .all(|a| a.actor == Some(MemberId::from_uuid(alice)))
    );
    assert_eq!(page.next, None);

    let renamed = &page.items[2];
    assert_eq!(
        renamed.before,
        Some(Snapshot::Category(CategorySnapshot::Custom {
            name: "Fuel".into()
        }))
    );
    assert_eq!(renamed.changes(), [ActivityField::Name]);

    let Snapshot::Expense(expense) = &page.items[3].after else {
        panic!("an expense snapshot");
    };
    assert_eq!(
        expense.payers,
        [SnapshotPayer {
            member: MemberId::from_uuid(ben),
            amount: 9000
        }]
    );
    assert_eq!(expense.category, Some(CategoryId::from_uuid(category)));

    // Ben left the group but is still named; so is the deleted category.
    assert!(page.members.contains(&NamedMember {
        id: MemberId::from_uuid(ben),
        name: "Ben".into(),
        removed: true,
    }));
    assert!(
        page.members
            .iter()
            .any(|m| m.id.as_uuid() == alice && m.name == "Alice")
    );
    assert_eq!(page.categories.len(), 1);
    assert!(matches!(
        &page.categories[0].kind,
        CategoryKind::Custom { name, icon } if name.as_str() == "Petrol"
    ));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn pages_follow_the_ids_and_stay_in_their_group(pool: PgPool) {
    let (group, ..) = history(&pool).await;
    let repository = PgActivityRepository::new(pool.clone());
    let first = repository.list(group, None, 4).await.unwrap();
    assert_eq!(first.items.len(), 4);
    let second = repository.list(group, first.next, 4).await.unwrap();
    assert_eq!(second.items.len(), 3);
    assert_eq!(second.next, None);
    assert!(first.items.last().unwrap().id > second.items[0].id);

    let elsewhere = repository
        .list(GroupId::from_uuid(Uuid::from_u128(7)), None, 50)
        .await
        .unwrap();
    assert_eq!(elsewhere, ActivityPage::default());
}

/// Deleting a built-in category shows with its key; the expense that lost
/// it does not. Another group's log knows nothing of it.
#[sqlx::test(migrator = "MIGRATOR")]
async fn built_in_categories_show_when_deleted(pool: PgPool) {
    let (group, alice, _, _, dinner) = history(&pool).await;
    let user: Uuid = sqlx::query_scalar("SELECT user_id FROM group_members WHERE id = $1")
        .bind(alice)
        .fetch_one(&pool)
        .await
        .unwrap();
    let groceries = Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0001);
    execute(
        &pool,
        "UPDATE expenses SET category_id = $2, updated_by = $3 WHERE id = $1",
        &[dinner, groceries, user],
    )
    .await;
    let categories = PgCategoryRepository::new(pool.clone());
    let (id, by) = (CategoryId::from_uuid(groceries), UserId::from_uuid(user));
    categories.delete_built_in(group, id, by).await.unwrap();
    // Again, as from another device: nothing new.
    categories.delete_built_in(group, id, by).await.unwrap();

    let page = PgActivityRepository::new(pool)
        .list(group, None, 3)
        .await
        .unwrap();
    let events: Vec<_> = page.items.iter().map(|a| (a.event, a.object)).collect();
    assert_eq!(
        events,
        [
            (ActivityEvent::Deleted, groceries),
            (ActivityEvent::Changed, dinner),
            (ActivityEvent::Removed, Uuid::from_u128(0xb0b)),
        ]
    );
    for activity in &page.items[..1] {
        assert_eq!(activity.actor, Some(MemberId::from_uuid(alice)));
        assert_eq!(
            activity.after,
            Snapshot::Category(CategorySnapshot::BuiltIn {
                key: "groceries".into()
            })
        );
    }
}
