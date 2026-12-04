//! `PgReminderRepository` against `PostgreSQL`.

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::trip;

const DAY: TimeDelta = TimeDelta::hours(24);

/// Moves every reminder back in time.
async fn age(pool: &PgPool, by: &str) {
    sqlx::query("UPDATE payment_reminders SET created_at = created_at - $1::text::interval")
        .bind(by)
        .execute(pool)
        .await
        .unwrap();
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn records_a_reminder_once_within_the_interval(pool: PgPool) {
    let trip = trip(&pool).await;
    let reminders = PgReminderRepository::new(pool.clone());

    let first = reminders
        .record(trip.id, trip.alice_member, &[trip.bob, trip.bob], DAY)
        .await
        .unwrap();
    assert_eq!(first.recorded.len(), 1);
    assert_eq!(first.recorded[0].member, trip.bob);
    assert_eq!(first.wait, None);

    age(&pool, "20 hours").await;
    let second = reminders
        .record(trip.id, trip.alice_member, &[trip.carol, trip.bob], DAY)
        .await
        .unwrap();
    assert_eq!(
        second.recorded.iter().map(|r| r.member).collect::<Vec<_>>(),
        [trip.carol]
    );
    let wait = second.wait.unwrap();
    assert!(
        wait > TimeDelta::hours(3) + TimeDelta::minutes(59) && wait <= TimeDelta::hours(4),
        "{wait}"
    );

    age(&pool, "4 hours").await;
    let third = reminders
        .record(trip.id, trip.alice_member, &[trip.bob, trip.carol], DAY)
        .await
        .unwrap();
    assert_eq!(
        third.recorded.iter().map(|r| r.member).collect::<Vec<_>>(),
        [trip.bob]
    );
    assert!(third.wait.is_some());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_the_latest_reminder_per_member_of_one_sender(pool: PgPool) {
    let trip = trip(&pool).await;
    let reminders = PgReminderRepository::new(pool.clone());
    reminders
        .record(trip.id, trip.alice_member, &[trip.bob], DAY)
        .await
        .unwrap();
    age(&pool, "25 hours").await;
    let again = reminders
        .record(trip.id, trip.alice_member, &[trip.bob, trip.carol], DAY)
        .await
        .unwrap();
    reminders
        .record(trip.id, trip.bob, &[trip.carol], DAY)
        .await
        .unwrap();

    let mine = reminders
        .sent_within(trip.id, trip.alice_member, DAY)
        .await
        .unwrap();
    assert_eq!(mine, again.recorded);
    let mut members: Vec<MemberId> = vec![trip.bob, trip.carol];
    members.sort_unstable();
    assert_eq!(mine.iter().map(|r| r.member).collect::<Vec<_>>(), members);
    assert_eq!(
        reminders
            .sent_within(trip.id, trip.carol, DAY)
            .await
            .unwrap(),
        []
    );
}
