//! `PgVapidKeyRepository` against `PostgreSQL`.

use super::*;
use crate::postgres::MIGRATOR;

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_first_key_stored_stays(pool: PgPool) {
    let keys = PgVapidKeyRepository::new(pool);
    assert_eq!(keys.load_or_insert(&[1; 138]).await.unwrap(), [1; 138]);
    assert_eq!(keys.load_or_insert(&[2; 138]).await.unwrap(), [1; 138]);
}
