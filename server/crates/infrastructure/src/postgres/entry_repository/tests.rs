//! `PgEntryRepository` against `PostgreSQL`.

use application::ports::{ExpenseRepository, PaymentRepository};
use domain::{
    CategoryFilter, Expense, ExpenseDetails, ExpenseTitle, Money, Note, Payers, Payment,
    PaymentDetails, Period, Split,
};

use super::*;
use crate::postgres::testing::{Trip, eur, trip};
use crate::postgres::{MIGRATOR, PgExpenseRepository, PgPaymentRepository};

/// The built-in category `groceries`.
const GROCERIES: CategoryId =
    CategoryId::from_uuid(Uuid::from_u128(0x0000_0000_0000_7000_8000_0000_0000_0001));

fn day(day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 11, day).unwrap()
}

/// 90 € on the day, paid by Alice and split equally with Bob.
fn dinner(trip: &Trip, on: u32) -> ExpenseDetails {
    ExpenseDetails {
        title: ExpenseTitle::parse("Dinner").unwrap(),
        category: None,
        spent_on: day(on),
        amount: Money::new(9_000, eur()),
        rate: None,
        payers: Payers::one(trip.alice_member, Money::new(9_000, eur())).unwrap(),
        split: Split::Equal(vec![trip.alice_member, trip.bob]),
        note: None,
    }
}

/// Bob pays Alice 30 € on the day.
fn payback(trip: &Trip, on: u32) -> PaymentDetails {
    PaymentDetails {
        from: trip.bob,
        to: trip.alice_member,
        amount: Money::new(3_000, eur()),
        rate: None,
        paid_on: day(on),
        note: None,
    }
}

async fn record(pool: &PgPool, trip: &Trip, details: &ExpenseDetails) -> Expense {
    let amounts = details.amounts(eur()).unwrap();
    PgExpenseRepository::new(pool.clone())
        .add(trip.id, None, details, &amounts, trip.alice.id)
        .await
        .unwrap()
}

async fn pay(pool: &PgPool, trip: &Trip, details: &PaymentDetails) -> Payment {
    let base_amount = details.base_amount(eur()).unwrap();
    PgPaymentRepository::new(pool.clone())
        .add(trip.id, None, details, base_amount, trip.alice.id)
        .await
        .unwrap()
}

async fn ids(pool: &PgPool, trip: &Trip, filter: &EntryFilter) -> Vec<Uuid> {
    PgEntryRepository::new(pool.clone())
        .list(trip.id, filter, None, 50)
        .await
        .unwrap()
        .items
        .iter()
        .map(Entry::id)
        .collect()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn pages_mix_expenses_and_payments_newest_first(pool: PgPool) {
    let trip = trip(&pool).await;
    let first = record(&pool, &trip, &dinner(&trip, 1)).await;
    let third = pay(&pool, &trip, &payback(&trip, 3)).await;
    let second_a = record(&pool, &trip, &dinner(&trip, 2)).await;
    let second_b = pay(&pool, &trip, &payback(&trip, 2)).await;
    let entries = PgEntryRepository::new(pool.clone());
    let filter = EntryFilter::default();

    let page = entries.list(trip.id, &filter, None, 2).await.unwrap();
    assert_eq!(page.items[0], Entry::Payment(third.clone()));
    // UUIDv7s grow, so the later one comes first on the same day.
    assert_eq!(page.items[1], Entry::Payment(second_b.clone()));
    let next = page.next.unwrap();
    assert_eq!(next.date, day(2));
    assert_eq!(next.id, second_b.id.as_uuid());

    let page = entries.list(trip.id, &filter, Some(next), 2).await.unwrap();
    // Expenses come with their shares.
    assert_eq!(page.items[0], Entry::Expense(second_a));
    assert_eq!(page.items[1], Entry::Expense(first));
    assert_eq!(page.next, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_entries_and_other_groups_stay_out(pool: PgPool) {
    let trip = trip(&pool).await;
    let kept = record(&pool, &trip, &dinner(&trip, 1)).await;
    let gone = record(&pool, &trip, &dinner(&trip, 2)).await;
    PgExpenseRepository::new(pool.clone())
        .delete(trip.id, gone.id, gone.version, trip.alice.id)
        .await
        .unwrap();
    let paid = pay(&pool, &trip, &payback(&trip, 3)).await;
    PgPaymentRepository::new(pool.clone())
        .delete(trip.id, paid.id, paid.version, trip.alice.id)
        .await
        .unwrap();

    assert_eq!(
        ids(&pool, &trip, &EntryFilter::default()).await,
        [kept.id.as_uuid()]
    );
    let entries = PgEntryRepository::new(pool.clone());
    let other = GroupId::from_uuid(Uuid::from_u128(1));
    let page = entries
        .list(other, &EntryFilter::default(), None, 50)
        .await
        .unwrap();
    assert_eq!(page.items, Vec::new());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn filters_combine(pool: PgPool) {
    let trip = trip(&pool).await;
    let market = record(
        &pool,
        &trip,
        &ExpenseDetails {
            title: ExpenseTitle::parse("Mercado da Ribeira").unwrap(),
            category: Some(GROCERIES),
            spent_on: day(3),
            payers: Payers::one(trip.bob, Money::new(9_000, eur())).unwrap(),
            split: Split::Equal(vec![trip.bob, trip.carol]),
            ..dinner(&trip, 3)
        },
    )
    .await;
    let dinner = record(
        &pool,
        &trip,
        &ExpenseDetails {
            note: Note::parse("Größere Portionen").unwrap(),
            ..dinner(&trip, 1)
        },
    )
    .await;
    let cash = pay(
        &pool,
        &trip,
        &PaymentDetails {
            note: Note::parse("Cash after the MERCADO").unwrap(),
            ..payback(&trip, 2)
        },
    )
    .await;
    let search = |text: &str| EntryFilter {
        text: SearchText::parse(text).unwrap(),
        ..EntryFilter::default()
    };

    assert_eq!(
        ids(&pool, &trip, &search("mercado")).await,
        [market.id.as_uuid(), cash.id.as_uuid()]
    );
    // Case is ignored beyond ASCII, though ß is not ss, and notes count.
    assert_eq!(
        ids(&pool, &trip, &search("GRÖSSERE")).await,
        Vec::<Uuid>::new()
    );
    assert_eq!(
        ids(&pool, &trip, &search("GRÖẞERE")).await,
        [dinner.id.as_uuid()]
    );
    // Wildcards of LIKE are plain text.
    assert_eq!(ids(&pool, &trip, &search("%")).await, Vec::<Uuid>::new());

    let groceries = EntryFilter {
        category: CategoryFilter::Only(GROCERIES),
        ..EntryFilter::default()
    };
    assert_eq!(ids(&pool, &trip, &groceries).await, [market.id.as_uuid()]);
    let uncategorized = EntryFilter {
        category: CategoryFilter::Uncategorized,
        ..EntryFilter::default()
    };
    assert_eq!(
        ids(&pool, &trip, &uncategorized).await,
        [dinner.id.as_uuid()]
    );

    let carol = EntryFilter {
        member: Some(trip.carol),
        ..EntryFilter::default()
    };
    assert_eq!(ids(&pool, &trip, &carol).await, [market.id.as_uuid()]);
    let alice = EntryFilter {
        member: Some(trip.alice_member),
        ..EntryFilter::default()
    };
    assert_eq!(
        ids(&pool, &trip, &alice).await,
        [cash.id.as_uuid(), dinner.id.as_uuid()]
    );

    let until_the_second = EntryFilter {
        period: Period::new(Some(day(2)), Some(day(2))).unwrap(),
        ..EntryFilter::default()
    };
    assert_eq!(
        ids(&pool, &trip, &until_the_second).await,
        [cash.id.as_uuid()]
    );
    let bob_searching = EntryFilter {
        member: Some(trip.bob),
        ..search("mercado")
    };
    assert_eq!(
        ids(&pool, &trip, &bob_searching).await,
        [market.id.as_uuid(), cash.id.as_uuid()]
    );
}
