//! `PgPaymentRepository` against `PostgreSQL`.

use std::time::Duration;

use application::ports::{GroupRepository, NewGroup};
use domain::{GroupPermissions, Name, RateSnapshot, RateSource, parse_rate};

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::{Trip, eur, trip};

/// Bob pays Alice 30 € on the given day in November 2026.
fn transfer(trip: &Trip, day: u32) -> PaymentDetails {
    PaymentDetails {
        from: trip.bob,
        to: trip.alice_member,
        amount: Money::new(3_000, eur()),
        rate: None,
        paid_on: NaiveDate::from_ymd_opt(2026, 11, day).unwrap(),
        note: None,
    }
}

async fn add(pool: &PgPool, trip: &Trip, details: &PaymentDetails) -> Result<Payment, WriteError> {
    let base = details.base_amount(eur()).unwrap();
    PgPaymentRepository::new(pool.clone())
        .add(trip.id, None, details, base, trip.alice.id)
        .await
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn stores_a_payment_as_entered(pool: PgPool) {
    let trip = trip(&pool).await;
    let details = PaymentDetails {
        amount: Money::new(10_000, Currency::from_code("CHF").unwrap()),
        rate: Some(RateSnapshot {
            value: parse_rate("1.0712").unwrap(),
            source: RateSource::Manual,
        }),
        note: Note::parse("Cash at the station").unwrap(),
        ..transfer(&trip, 2)
    };
    let added = add(&pool, &trip, &details).await.unwrap();
    assert_eq!(added.details, details);
    assert_eq!(added.base_amount, Money::new(10_712, eur()));
    assert_eq!(added.created_by, Some(trip.alice_member));
    assert_eq!(added.version, 1);
    let payments = PgPaymentRepository::new(pool.clone());
    assert_eq!(payments.find(trip.id, added.id).await.unwrap(), Some(added));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_newest_first_in_pages(pool: PgPool) {
    let trip = trip(&pool).await;
    let first = add(&pool, &trip, &transfer(&trip, 1)).await.unwrap();
    let third = add(&pool, &trip, &transfer(&trip, 3)).await.unwrap();
    let second = add(&pool, &trip, &transfer(&trip, 2)).await.unwrap();
    let payments = PgPaymentRepository::new(pool.clone());

    let page = payments.list(trip.id, None, 2).await.unwrap();
    let ids: Vec<_> = page.items.iter().map(|payment| payment.id).collect();
    assert_eq!(ids, [third.id, second.id]);
    let page = payments.list(trip.id, page.next, 2).await.unwrap();
    let ids: Vec<_> = page.items.iter().map(|payment| payment.id).collect();
    assert_eq!(ids, [first.id]);
    assert_eq!(page.next, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn updates_and_deletes_check_the_version(pool: PgPool) {
    let trip = trip(&pool).await;
    let payments = PgPaymentRepository::new(pool.clone());
    let added = add(&pool, &trip, &transfer(&trip, 1)).await.unwrap();
    let back = PaymentDetails {
        from: trip.alice_member,
        to: trip.bob,
        ..transfer(&trip, 2)
    };
    let base = back.base_amount(eur()).unwrap();

    let outdated = payments
        .update(trip.id, added.id, 2, &back, base, trip.alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    let updated = payments
        .update(trip.id, added.id, 1, &back, base, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(updated.details, back);
    assert_eq!(updated.version, 2);

    let outdated = payments.delete(trip.id, added.id, 1, trip.alice.id).await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    payments
        .delete(trip.id, added.id, 2, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(payments.find(trip.id, added.id).await.unwrap(), None);
    let again = payments.delete(trip.id, added.id, 3, trip.alice.id).await;
    assert!(matches!(again, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_of_other_groups_cannot_pay(pool: PgPool) {
    let trip = trip(&pool).await;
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
        .unwrap();
    let outsider = PaymentDetails {
        from: flat.members[0].id,
        ..transfer(&trip, 1)
    };
    assert!(matches!(
        add(&pool, &trip, &outsider).await,
        Err(WriteError::MemberUnknown)
    ));
    // The payment of another group is not found there.
    let added = add(&pool, &trip, &transfer(&trip, 1)).await.unwrap();
    let payments = PgPaymentRepository::new(pool.clone());
    assert_eq!(payments.find(flat.group.id, added.id).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn removed_members_may_still_pay_and_stay_visible(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.groups
        .remove_member(trip.id, trip.bob, 1, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(trip.groups.removed_members(trip.id).await.unwrap(), []);
    add(&pool, &trip, &transfer(&trip, 1)).await.unwrap();
    let removed = trip.groups.removed_members(trip.id).await.unwrap();
    assert_eq!(removed.iter().map(|m| m.id).collect::<Vec<_>>(), [trip.bob]);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn a_base_currency_change_waits_for_a_payment_being_saved(pool: PgPool) {
    let trip = trip(&pool).await;
    let mut saving = pool.begin().await.unwrap();
    lock_group(&mut saving, trip.id, eur()).await.unwrap();
    sqlx::query(
        "INSERT INTO settlements (group_id, from_member_id, to_member_id, amount, currency,
                                  base_amount, settled_on)
         VALUES ($1, $2, $3, 3000, 'EUR', 3000, '2026-11-02')",
    )
    .bind(trip.id.as_uuid())
    .bind(trip.bob.as_uuid())
    .bind(trip.alice_member.as_uuid())
    .execute(&mut *saving)
    .await
    .unwrap();

    let mut francs = trip.groups.find(trip.id).await.unwrap().unwrap().group;
    francs.base_currency = Currency::from_code("CHF").unwrap();
    let change = tokio::spawn({
        let groups = crate::postgres::PgGroupRepository::new(pool.clone());
        let by = trip.alice.id;
        async move { groups.update(&francs, by).await }
    });
    tokio::time::sleep(Duration::from_millis(200)).await;
    assert!(!change.is_finished(), "the change did not wait");
    saving.commit().await.unwrap();
    assert!(matches!(change.await.unwrap(), Err(WriteError::HasEntries)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn amounts_must_be_in_the_base_currency(pool: PgPool) {
    let trip = trip(&pool).await;
    let details = transfer(&trip, 1);
    let francs = Money::new(3_000, Currency::from_code("CHF").unwrap());
    let added = PgPaymentRepository::new(pool.clone())
        .add(trip.id, None, &details, francs, trip.alice.id)
        .await;
    assert!(matches!(added, Err(WriteError::BaseCurrencyChanged)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_the_id_a_client_chose_once(pool: PgPool) {
    let trip = trip(&pool).await;
    let payments = PgPaymentRepository::new(pool.clone());
    let id = PaymentId::from_uuid(Uuid::from_u128(0x0190_0000_0000_7000_8000_0000_0000_0001));
    let details = transfer(&trip, 2);
    let added = payments
        .add(trip.id, Some(id), &details, details.amount, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(added.id, id);
    let again = payments
        .add(trip.id, Some(id), &details, details.amount, trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::IdTaken)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_log_marks_payments_made_through_an_agent(pool: PgPool) {
    use application::ports::ActivityRepository;
    use domain::ActingAgent;

    use crate::postgres::PgActivityRepository;

    let trip = trip(&pool).await;
    let payments = PgPaymentRepository::new(pool.clone());
    let claude = ActingAgent::App {
        name: "Claude (claude.ai)".to_owned(),
    };
    let added =
        application::acting::through(claude.clone(), add(&pool, &trip, &transfer(&trip, 1)))
            .await
            .unwrap();
    let later = transfer(&trip, 2);
    let base = later.base_amount(eur()).unwrap();
    application::acting::through(
        ActingAgent::Key,
        payments.update(trip.id, added.id, 1, &later, base, trip.alice.id),
    )
    .await
    .unwrap();
    add(&pool, &trip, &transfer(&trip, 3)).await.unwrap();

    let page = PgActivityRepository::new(pool.clone())
        .list(trip.id, None, 3)
        .await
        .unwrap();
    let agents: Vec<_> = page
        .items
        .iter()
        .map(|activity| activity.agent.clone())
        .collect();
    assert_eq!(agents, [None, Some(ActingAgent::Key), Some(claude)]);
}
