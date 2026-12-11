//! `PgPayeeRepository` against `PostgreSQL`.

use domain::PayeeDetails;

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::trip;

#[sqlx::test(migrator = "MIGRATOR")]
async fn saves_replaces_and_deletes_a_users_details(pool: PgPool) {
    let trip = trip(&pool).await;
    let payees = PgPayeeRepository::new(pool.clone());
    let alice = trip.alice.id;
    assert!(payees.find(alice).await.unwrap().is_empty());

    let all = PayeeDetails::new(
        Some(PayPalMe::parse("AliceA1").unwrap()),
        Some(Iban::parse("DE89 3704 0044 0532 0130 00").unwrap()),
        Some(PayeeDetails::parse_account_holder("Alice Example").unwrap()),
        Some(WeroContact::parse("+49 170 1234567").unwrap()),
    )
    .unwrap();
    payees.save(alice, &all).await.unwrap();
    assert_eq!(payees.find(alice).await.unwrap(), all);

    let wero_only = PayeeDetails::new(
        None,
        None,
        None,
        Some(WeroContact::parse("a@example.org").unwrap()),
    )
    .unwrap();
    payees.save(alice, &wero_only).await.unwrap();
    assert_eq!(payees.find(alice).await.unwrap(), wero_only);

    payees.save(alice, &PayeeDetails::default()).await.unwrap();
    assert!(payees.find(alice).await.unwrap().is_empty());
    let rows: i64 = sqlx::query_scalar("SELECT count(*) FROM payment_details")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(rows, 0);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn leaves_out_what_no_longer_parses(pool: PgPool) {
    let trip = trip(&pool).await;
    // The database's check takes it; the check digits are wrong.
    sqlx::query(
        "INSERT INTO payment_details (user_id, iban, account_holder, wero)
         VALUES ($1, 'DE88370400440532013000', 'Alice', '+491701234567')",
    )
    .bind(trip.alice.id.as_uuid())
    .execute(&pool)
    .await
    .unwrap();

    let found = PgPayeeRepository::new(pool)
        .find(trip.alice.id)
        .await
        .unwrap();
    assert!(found.iban().is_none());
    assert!(found.account_holder().is_none());
    assert_eq!(found.wero().unwrap().as_str(), "+491701234567");
}
