//! `PgMutedGroupRepository` against `PostgreSQL`.

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::trip;

#[sqlx::test(migrator = "MIGRATOR")]
async fn mutes_and_unmutes_a_group_for_a_member(pool: PgPool) {
    let trip = trip(&pool).await;
    let muted = PgMutedGroupRepository::new(pool.clone());
    assert!(!muted.is_muted(trip.id, trip.bob).await.unwrap());

    for _ in 0..2 {
        muted.set_muted(trip.id, trip.bob, true).await.unwrap();
    }
    assert!(muted.is_muted(trip.id, trip.bob).await.unwrap());
    assert!(!muted.is_muted(trip.id, trip.carol).await.unwrap());

    for _ in 0..2 {
        muted.set_muted(trip.id, trip.bob, false).await.unwrap();
    }
    assert!(!muted.is_muted(trip.id, trip.bob).await.unwrap());
}
