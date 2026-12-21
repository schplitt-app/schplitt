//! `PgExpenseRepository` against `PostgreSQL`.

use std::time::Duration;

use application::ports::{CategoryRepository, GroupRepository, NewGroup, NewUser, UserRepository};
use domain::{CategoryName, Group, GroupPermissions, Name, User};

use domain::{RateSnapshot, RateSource, parse_rate};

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

fn eur() -> Currency {
    Currency::from_code("EUR").unwrap()
}

/// Alice's group "Trip" in euros, with the placeholder Bob.
struct Trip {
    groups: PgGroupRepository,
    expenses: PgExpenseRepository,
    id: GroupId,
    alice: User,
    alice_member: MemberId,
    bob: MemberId,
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
                base_currency: eur(),
                permissions: GroupPermissions::default(),
                categories: Vec::new(),
            },
            &alice,
        )
        .await
        .unwrap();
    let bob = groups
        .add_placeholder(
            created.group.id,
            None,
            &Name::parse("Bob").unwrap(),
            alice.id,
        )
        .await
        .unwrap();
    Trip {
        groups,
        expenses: PgExpenseRepository::new(pool.clone()),
        id: created.group.id,
        alice_member: created.members[0].id,
        alice,
        bob: bob.id,
    }
}

impl Trip {
    /// 90 € on the given day in November 2026, paid by Alice and split
    /// equally with Bob.
    fn dinner(&self, day: u32) -> ExpenseDetails {
        ExpenseDetails {
            title: ExpenseTitle::parse("Dinner").unwrap(),
            category: None,
            spent_on: NaiveDate::from_ymd_opt(2026, 11, day).unwrap(),
            amount: Money::new(9_000, eur()),
            rate: None,
            payers: Payers::one(self.alice_member, Money::new(9_000, eur())).unwrap(),
            split: Split::Equal(vec![self.alice_member, self.bob]),
            note: None,
        }
    }

    async fn add(&self, details: &ExpenseDetails) -> Result<Expense, WriteError> {
        let amounts = details.amounts(eur()).unwrap();
        self.expenses
            .add(self.id, None, details, &amounts, self.alice.id)
            .await
    }

    async fn group(&self) -> Group {
        self.groups.find(self.id).await.unwrap().unwrap().group
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn stores_an_expense_as_entered_with_its_payers_and_shares(pool: PgPool) {
    let trip = trip(&pool).await;
    let details = ExpenseDetails {
        amount: Money::new(10_000, Currency::from_code("USD").unwrap()),
        payers: Payers::new([(trip.alice_member, 4_000), (trip.bob, 6_000)]).unwrap(),
        rate: Some(RateSnapshot {
            value: parse_rate("0.9234").unwrap(),
            source: RateSource::Manual,
        }),
        split: Split::Shares(vec![(trip.bob, 2), (trip.alice_member, 1)]),
        note: Note::parse("Pizza\nand wine").unwrap(),
        ..trip.dinner(1)
    };
    let added = trip.add(&details).await.unwrap();

    assert_eq!(added.version, 1);
    assert_eq!(added.created_by, Some(trip.alice_member));
    assert_eq!(added.details.rate, details.rate);
    assert_eq!(added.details.note, details.note);
    assert_eq!(added.amounts, details.amounts(eur()).unwrap());
    // Shares come back ordered by member.
    let mut weights = vec![(trip.alice_member, 1), (trip.bob, 2)];
    weights.sort_unstable();
    assert_eq!(added.details.split, Split::Shares(weights));
    assert_eq!(
        trip.expenses.find(trip.id, added.id).await.unwrap(),
        Some(added)
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_every_split_method(pool: PgPool) {
    let trip = trip(&pool).await;
    let mut members = vec![trip.alice_member, trip.bob];
    members.sort_unstable();
    for split in [
        Split::Equal(members.clone()),
        Split::Percent(vec![(members[0], 2_500), (members[1], 7_500)]),
        Split::Exact(vec![(members[0], 1_000), (members[1], 8_000)]),
    ] {
        let details = ExpenseDetails {
            split: split.clone(),
            ..trip.dinner(1)
        };
        let added = trip.add(&details).await.unwrap();
        assert_eq!(added.details.split, split);
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_newest_first_in_pages(pool: PgPool) {
    let trip = trip(&pool).await;
    let first = trip.add(&trip.dinner(1)).await.unwrap();
    let third = trip.add(&trip.dinner(3)).await.unwrap();
    let second_a = trip.add(&trip.dinner(2)).await.unwrap();
    let second_b = trip.add(&trip.dinner(2)).await.unwrap();

    let page = trip.expenses.list(trip.id, None, 2).await.unwrap();
    let ids: Vec<_> = page.items.iter().map(|expense| expense.id).collect();
    assert_eq!(ids, [third.id, second_b.id]);
    assert_eq!(page.items[0], third);

    let page = trip.expenses.list(trip.id, page.next, 2).await.unwrap();
    let ids: Vec<_> = page.items.iter().map(|expense| expense.id).collect();
    assert_eq!(ids, [second_a.id, first.id]);
    assert_eq!(page.next, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn updates_replace_the_shares(pool: PgPool) {
    let trip = trip(&pool).await;
    let added = trip.add(&trip.dinner(1)).await.unwrap();
    let lunch = ExpenseDetails {
        title: ExpenseTitle::parse("Lunch").unwrap(),
        payers: Payers::one(trip.bob, Money::new(9_000, eur())).unwrap(),
        split: Split::Exact(vec![(trip.bob, 9_000)]),
        ..trip.dinner(2)
    };
    let amounts = lunch.amounts(eur()).unwrap();

    let outdated = trip
        .expenses
        .update(trip.id, added.id, 2, &lunch, &amounts, trip.alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    let updated = trip
        .expenses
        .update(trip.id, added.id, 1, &lunch, &amounts, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(updated.version, 2);
    assert_eq!(updated.details, lunch);
    assert_eq!(updated.amounts, amounts);
    assert_eq!(updated.created_by, Some(trip.alice_member));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_expenses_are_gone(pool: PgPool) {
    let trip = trip(&pool).await;
    let added = trip.add(&trip.dinner(1)).await.unwrap();
    let outdated = trip
        .expenses
        .delete(trip.id, added.id, 2, trip.alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    trip.expenses
        .delete(trip.id, added.id, 1, trip.alice.id)
        .await
        .unwrap();

    assert_eq!(trip.expenses.find(trip.id, added.id).await.unwrap(), None);
    let page = trip.expenses.list(trip.id, None, 10).await.unwrap();
    assert_eq!(page.items, []);
    let again = trip
        .expenses
        .delete(trip.id, added.id, 2, trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::NotFound)));
    let details = trip.dinner(1);
    let update = trip
        .expenses
        .update(
            trip.id,
            added.id,
            2,
            &details,
            &details.amounts(eur()).unwrap(),
            trip.alice.id,
        )
        .await;
    assert!(matches!(update, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn groups_only_see_their_own_expenses(pool: PgPool) {
    let trip = trip(&pool).await;
    let added = trip.add(&trip.dinner(1)).await.unwrap();
    let flat = trip
        .groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Flat").unwrap(),
                base_currency: eur(),
                permissions: GroupPermissions::default(),
                categories: Vec::new(),
            },
            &trip.alice,
        )
        .await
        .unwrap()
        .group
        .id;
    assert_eq!(trip.expenses.find(flat, added.id).await.unwrap(), None);
    let deleted = trip.expenses.delete(flat, added.id, 1, trip.alice.id).await;
    assert!(matches!(deleted, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_groups_get_no_expenses(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    assert!(matches!(
        trip.add(&trip.dinner(1)).await,
        Err(WriteError::NotFound)
    ));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn categories_must_be_available(pool: PgPool) {
    let trip = trip(&pool).await;
    let categories = PgCategoryRepository::new(pool.clone());
    // The former built-in category is the group's copy, or none.
    let groceries = CategoryId::from_uuid(sqlx::types::Uuid::from_u128(
        0x0000_0000_0000_7000_8000_0000_0000_0001,
    ));
    let fuel = categories
        .add(
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
            trip.alice.id,
        )
        .await
        .unwrap();
    let with = |category| ExpenseDetails {
        category: Some(category),
        ..trip.dinner(1)
    };
    assert!(trip.add(&with(groceries)).await.is_ok());
    assert!(trip.add(&with(fuel.id)).await.is_ok());

    categories
        .delete(trip.id, fuel.id, 1, trip.alice.id)
        .await
        .unwrap();
    assert!(matches!(
        trip.add(&with(fuel.id)).await,
        Err(WriteError::CategoryUnavailable)
    ));
    let unknown = CategoryId::from_uuid(Uuid::from_u128(42));
    assert!(matches!(
        trip.add(&with(unknown)).await,
        Err(WriteError::CategoryUnavailable)
    ));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn amounts_must_be_in_the_base_currency(pool: PgPool) {
    let trip = trip(&pool).await;
    let details = trip.dinner(1);
    let francs = ExpenseDetails {
        amount: Money::new(9_000, Currency::from_code("CHF").unwrap()),
        payers: Payers::one(
            trip.alice_member,
            Money::new(9_000, Currency::from_code("CHF").unwrap()),
        )
        .unwrap(),
        ..details.clone()
    }
    .amounts(Currency::from_code("CHF").unwrap())
    .unwrap();
    let added = trip
        .expenses
        .add(trip.id, None, &details, &francs, trip.alice.id)
        .await;
    assert!(matches!(added, Err(WriteError::BaseCurrencyChanged)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_base_currency_change_waits_for_an_expense_being_saved(pool: PgPool) {
    let trip = trip(&pool).await;
    let details = trip.dinner(1);
    let amounts = details.amounts(eur()).unwrap();

    // The expense's transaction holds its share lock on the group until
    // it commits.
    let mut saving = pool.begin().await.unwrap();
    lock_group(&mut saving, trip.id, amounts.base_amount.currency())
        .await
        .unwrap();
    let id: Uuid = sqlx::query_scalar(
        "WITH e AS (
             INSERT INTO expenses (group_id, title, spent_on, amount, currency, base_amount,
                                   split_method)
             VALUES ($1, 'Dinner', '2026-11-01', 9000, 'EUR', 9000, 'equal') RETURNING id)
         INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
         SELECT $1, id, $2, 9000, 9000 FROM e RETURNING expense_id",
    )
    .bind(trip.id.as_uuid())
    .bind(trip.alice_member.as_uuid())
    .fetch_one(&mut *saving)
    .await
    .unwrap();

    let mut francs = trip.group().await;
    francs.base_currency = Currency::from_code("CHF").unwrap();
    let change = tokio::spawn({
        let groups = PgGroupRepository::new(pool.clone());
        let by = trip.alice.id;
        async move { groups.update(&francs, by).await }
    });
    tokio::time::sleep(Duration::from_millis(200)).await;
    assert!(!change.is_finished(), "the change did not wait");
    saving.commit().await.unwrap();

    assert!(matches!(change.await.unwrap(), Err(WriteError::HasEntries)));
    assert!(
        trip.expenses
            .find(trip.id, ExpenseId::from_uuid(id))
            .await
            .unwrap()
            .is_some()
    );
    assert_eq!(trip.group().await.base_currency, eur());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_expense_waits_for_a_base_currency_change_and_fails(pool: PgPool) {
    let trip = trip(&pool).await;
    let mut changing = pool.begin().await.unwrap();
    sqlx::query("UPDATE groups SET base_currency = 'CHF', version = version + 1 WHERE id = $1")
        .bind(trip.id.as_uuid())
        .execute(&mut *changing)
        .await
        .unwrap();

    let saving = tokio::spawn({
        let expenses = PgExpenseRepository::new(pool.clone());
        let details = trip.dinner(1);
        let (group, by) = (trip.id, trip.alice.id);
        async move {
            let amounts = details.amounts(eur()).unwrap();
            expenses.add(group, None, &details, &amounts, by).await
        }
    });
    tokio::time::sleep(Duration::from_millis(200)).await;
    assert!(!saving.is_finished(), "the expense did not wait");
    changing.commit().await.unwrap();

    assert!(matches!(
        saving.await.unwrap(),
        Err(WriteError::BaseCurrencyChanged)
    ));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn groups_show_removed_members_while_they_are_in_expenses(pool: PgPool) {
    let trip = trip(&pool).await;
    let carol = trip
        .groups
        .add_placeholder(trip.id, None, &Name::parse("Carol").unwrap(), trip.alice.id)
        .await
        .unwrap();
    let paid_by_bob = trip
        .add(&ExpenseDetails {
            payers: Payers::one(trip.bob, Money::new(9_000, eur())).unwrap(),
            split: Split::Equal(vec![trip.alice_member]),
            ..trip.dinner(1)
        })
        .await
        .unwrap();
    for member in [trip.bob, carol.id] {
        trip.groups
            .remove_member(trip.id, member, 1, trip.alice.id)
            .await
            .unwrap();
    }

    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    let members: Vec<_> = group.members.iter().map(|m| m.id).collect();
    assert_eq!(members, [trip.alice_member]);
    let removed = trip.groups.removed_members(trip.id).await.unwrap();
    let ids: Vec<_> = removed.iter().map(|m| m.id).collect();
    assert_eq!(ids, [trip.bob]);
    assert_eq!(removed[0].display_name, "Bob");
    assert_eq!(removed[0].version, 2);

    trip.expenses
        .delete(trip.id, paid_by_bob.id, 1, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(trip.groups.removed_members(trip.id).await.unwrap(), []);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn participants_count_as_involved_too(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.add(&trip.dinner(1)).await.unwrap();
    trip.groups
        .remove_member(trip.id, trip.bob, 1, trip.alice.id)
        .await
        .unwrap();
    let removed = trip.groups.removed_members(trip.id).await.unwrap();
    let ids: Vec<_> = removed.iter().map(|m| m.id).collect();
    assert_eq!(ids, [trip.bob]);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn expenses_keep_removed_members_but_do_not_add_them(pool: PgPool) {
    let trip = trip(&pool).await;
    let dinner = trip.add(&trip.dinner(1)).await.unwrap();
    let lunch = ExpenseDetails {
        split: Split::Equal(vec![trip.alice_member]),
        ..trip.dinner(2)
    };
    let lunch = trip.add(&lunch).await.unwrap();
    trip.groups
        .remove_member(trip.id, trip.bob, 1, trip.alice.id)
        .await
        .unwrap();

    assert!(matches!(
        trip.add(&trip.dinner(3)).await,
        Err(WriteError::MemberRemoved)
    ));
    let details = trip.dinner(1);
    let amounts = details.amounts(eur()).unwrap();
    let kept = trip
        .expenses
        .update(trip.id, dinner.id, 1, &details, &amounts, trip.alice.id)
        .await;
    assert!(kept.is_ok());
    let added = trip
        .expenses
        .update(trip.id, lunch.id, 1, &details, &amounts, trip.alice.id)
        .await;
    assert!(matches!(added, Err(WriteError::MemberRemoved)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn an_expense_waits_for_a_member_being_removed_and_fails(pool: PgPool) {
    let trip = trip(&pool).await;
    let mut removing = pool.begin().await.unwrap();
    sqlx::query("UPDATE group_members SET deleted_at = now() WHERE id = $1")
        .bind(trip.bob.as_uuid())
        .execute(&mut *removing)
        .await
        .unwrap();

    let saving = tokio::spawn({
        let expenses = PgExpenseRepository::new(pool.clone());
        let details = trip.dinner(1);
        let (group, by) = (trip.id, trip.alice.id);
        async move {
            let amounts = details.amounts(eur()).unwrap();
            expenses.add(group, None, &details, &amounts, by).await
        }
    });
    tokio::time::sleep(Duration::from_millis(200)).await;
    assert!(!saving.is_finished(), "the expense did not wait");
    removing.commit().await.unwrap();

    assert!(matches!(
        saving.await.unwrap(),
        Err(WriteError::MemberRemoved)
    ));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_the_id_a_client_chose_once(pool: PgPool) {
    let trip = trip(&pool).await;
    let id = ExpenseId::from_uuid(Uuid::from_u128(0x0190_0000_0000_7000_8000_0000_0000_0001));
    let details = trip.dinner(1);
    let amounts = details.amounts(eur()).unwrap();
    let added = trip
        .expenses
        .add(trip.id, Some(id), &details, &amounts, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(added.id, id);
    let again = trip
        .expenses
        .add(trip.id, Some(id), &details, &amounts, trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::IdTaken)));
}
