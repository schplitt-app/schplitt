//! `DeviceRepository` adapter for `PostgreSQL` (ADR 0008).

use application::ports::{DeviceRepository, Registration, RepositoryError, WriteError};
use async_trait::async_trait;
use domain::{
    DEVICE_RETENTION_DAYS, Device, DeviceId, MAX_DEVICES_PER_USER, NotificationSettings,
    PushAddress, Transport, UserId, WebPushKeys,
};
use sqlx::types::Uuid;
use sqlx::{FromRow, PgPool};

use super::{corrupt, storage};

pub struct PgDeviceRepository {
    pool: PgPool,
}

impl PgDeviceRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// Deletes devices not registered for [`DEVICE_RETENTION_DAYS`] and
    /// returns how many. Apps register at every start, so these were
    /// most likely deleted without signing out.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    pub async fn delete_unseen(&self) -> Result<u64, RepositoryError> {
        let days = i32::try_from(DEVICE_RETENTION_DAYS).map_err(storage)?;
        let deleted = sqlx::query(DELETE_UNSEEN)
            .bind(days)
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(deleted.rows_affected())
    }
}

const FIND: &str = "
    SELECT id, user_id, transport, token, web_push_p256dh, web_push_auth,
           new_expenses, changed_expenses, payments, new_members, payment_reminders
    FROM devices WHERE id = $1 AND user_id = $2";

const UPDATE_NOTIFICATIONS: &str = "
    UPDATE devices
    SET new_expenses = $3, changed_expenses = $4, payments = $5, new_members = $6,
        payment_reminders = $7, updated_at = now()
    WHERE id = $1 AND user_id = $2
    RETURNING id, user_id, transport, token, web_push_p256dh, web_push_auth,
              new_expenses, changed_expenses, payments, new_members, payment_reminders";

/// A user's registrations wait for each other, so they keep at most
/// `MAX_DEVICES_PER_USER` devices. Taken before `LOCK_TOKEN`, always in
/// this order.
const LOCK_USER: &str =
    "SELECT pg_advisory_xact_lock(hashtext('devices.user_id'), hashtext($1::text))";

/// Registrations of the same token wait for each other, so the token
/// moves to one device instead of violating its unique key.
const LOCK_TOKEN: &str = "SELECT pg_advisory_xact_lock(hashtext('devices.token'), hashtext($1))";

/// Keeps another registration from moving this device's old token away
/// (and so deleting the device) while it gets its new one.
const LOCK_DEVICE: &str = "SELECT FROM devices WHERE id = $1 FOR UPDATE";

const MOVE_TOKEN: &str = "DELETE FROM devices WHERE token = $1 AND id <> $2";

/// Updates only a device of the same user, so another user's ID returns
/// no row. `xmax` is 0 for a row this statement inserted. The clock time,
/// unlike `now()`, orders registrations that waited for each other.
const UPSERT: &str = "
    INSERT INTO devices (id, user_id, transport, token, web_push_p256dh, web_push_auth,
                         last_seen_at)
    VALUES ($1, $2, $3, $4, $5, $6, clock_timestamp())
    ON CONFLICT (id) DO UPDATE
        SET transport = excluded.transport, token = excluded.token,
            web_push_p256dh = excluded.web_push_p256dh, web_push_auth = excluded.web_push_auth,
            last_seen_at = excluded.last_seen_at, updated_at = now()
        WHERE devices.user_id = excluded.user_id
    RETURNING xmax = 0 AS created, id, user_id, transport, token, web_push_p256dh,
              web_push_auth, new_expenses, changed_expenses, payments, new_members,
              payment_reminders";

/// Keeps the user's devices seen most recently; only a new device can
/// bring them over the limit.
const DROP_OLDEST: &str = "
    DELETE FROM devices WHERE id IN (
        SELECT id FROM devices WHERE user_id = $1
        ORDER BY last_seen_at DESC, id DESC
        OFFSET $2)";

const LIST_FOR_USERS: &str = "
    SELECT id, user_id, transport, token, web_push_p256dh, web_push_auth,
           new_expenses, changed_expenses, payments, new_members, payment_reminders
    FROM devices WHERE user_id = ANY($1)";

/// Only while the device still has the token that failed.
const DELETE_UNREACHABLE: &str = "DELETE FROM devices WHERE id = $1 AND token = $2";

const DELETE_UNSEEN: &str =
    "DELETE FROM devices WHERE last_seen_at < now() - make_interval(days => $1)";

#[expect(
    clippy::struct_excessive_bools,
    reason = "one column per notification setting"
)]
#[derive(FromRow)]
struct DeviceRow {
    id: Uuid,
    user_id: Uuid,
    transport: String,
    token: String,
    web_push_p256dh: Option<Vec<u8>>,
    web_push_auth: Option<Vec<u8>>,
    new_expenses: bool,
    changed_expenses: bool,
    payments: bool,
    new_members: bool,
    payment_reminders: bool,
}

#[derive(FromRow)]
struct UpsertRow {
    created: bool,
    #[sqlx(flatten)]
    device: DeviceRow,
}

fn transport_name(transport: Transport) -> &'static str {
    match transport {
        Transport::Fcm => "fcm",
        Transport::Apns => "apns",
        Transport::ApnsSandbox => "apns_sandbox",
        Transport::UnifiedPush => "unifiedpush",
    }
}

impl TryFrom<DeviceRow> for Device {
    type Error = RepositoryError;

    fn try_from(row: DeviceRow) -> Result<Self, Self::Error> {
        let transport = match row.transport.as_str() {
            "fcm" => Transport::Fcm,
            "apns" => Transport::Apns,
            "apns_sandbox" => Transport::ApnsSandbox,
            "unifiedpush" => Transport::UnifiedPush,
            _ => return Err(corrupt("unknown push transport")),
        };
        let keys = match (row.web_push_p256dh, row.web_push_auth) {
            (Some(p256dh), Some(auth)) => Some(WebPushKeys::new(&p256dh, &auth).map_err(storage)?),
            _ => None,
        };
        Ok(Self {
            id: DeviceId::from_uuid(row.id),
            user: UserId::from_uuid(row.user_id),
            address: PushAddress::new(transport, &row.token, keys).map_err(storage)?,
            notifications: NotificationSettings {
                new_expenses: row.new_expenses,
                changed_expenses: row.changed_expenses,
                payments: row.payments,
                new_members: row.new_members,
                payment_reminders: row.payment_reminders,
            },
        })
    }
}

#[async_trait]
impl DeviceRepository for PgDeviceRepository {
    async fn register(
        &self,
        user: UserId,
        id: DeviceId,
        address: &PushAddress,
    ) -> Result<Registration, WriteError> {
        let mut transaction = self.pool.begin().await.map_err(storage)?;
        sqlx::query(LOCK_USER)
            .bind(user.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        sqlx::query(LOCK_TOKEN)
            .bind(address.token())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        sqlx::query(LOCK_DEVICE)
            .bind(id.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        sqlx::query(MOVE_TOKEN)
            .bind(address.token())
            .bind(id.as_uuid())
            .execute(&mut *transaction)
            .await
            .map_err(storage)?;
        let keys = address.web_push_keys();
        let row: Option<UpsertRow> = sqlx::query_as(UPSERT)
            .bind(id.as_uuid())
            .bind(user.as_uuid())
            .bind(transport_name(address.transport()))
            .bind(address.token())
            .bind(keys.map(|keys| keys.p256dh().as_slice()))
            .bind(keys.map(|keys| keys.auth().as_slice()))
            .fetch_optional(&mut *transaction)
            .await
            .map_err(storage)?;
        let row = row.ok_or(WriteError::IdTaken)?;
        if row.created {
            sqlx::query(DROP_OLDEST)
                .bind(user.as_uuid())
                .bind(i64::try_from(MAX_DEVICES_PER_USER).map_err(storage)?)
                .execute(&mut *transaction)
                .await
                .map_err(storage)?;
        }
        transaction.commit().await.map_err(storage)?;
        let device = Device::try_from(row.device)?;
        Ok(if row.created {
            Registration::Created(device)
        } else {
            Registration::Updated(device)
        })
    }

    async fn find(&self, user: UserId, id: DeviceId) -> Result<Option<Device>, RepositoryError> {
        let row: Option<DeviceRow> = sqlx::query_as(FIND)
            .bind(id.as_uuid())
            .bind(user.as_uuid())
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        row.map(Device::try_from).transpose()
    }

    async fn update_notifications(
        &self,
        user: UserId,
        id: DeviceId,
        notifications: NotificationSettings,
    ) -> Result<Option<Device>, RepositoryError> {
        let row: Option<DeviceRow> = sqlx::query_as(UPDATE_NOTIFICATIONS)
            .bind(id.as_uuid())
            .bind(user.as_uuid())
            .bind(notifications.new_expenses)
            .bind(notifications.changed_expenses)
            .bind(notifications.payments)
            .bind(notifications.new_members)
            .bind(notifications.payment_reminders)
            .fetch_optional(&self.pool)
            .await
            .map_err(storage)?;
        row.map(Device::try_from).transpose()
    }

    async fn delete(&self, user: UserId, id: DeviceId) -> Result<bool, RepositoryError> {
        let deleted = sqlx::query("DELETE FROM devices WHERE id = $1 AND user_id = $2")
            .bind(id.as_uuid())
            .bind(user.as_uuid())
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(deleted.rows_affected() > 0)
    }

    async fn list_for_users(&self, users: &[UserId]) -> Result<Vec<Device>, RepositoryError> {
        let users: Vec<Uuid> = users.iter().map(|user| user.as_uuid()).collect();
        let rows: Vec<DeviceRow> = sqlx::query_as(LIST_FOR_USERS)
            .bind(users)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?;
        rows.into_iter().map(Device::try_from).collect()
    }

    async fn delete_unreachable(&self, id: DeviceId, token: &str) -> Result<bool, RepositoryError> {
        let deleted = sqlx::query(DELETE_UNREACHABLE)
            .bind(id.as_uuid())
            .bind(token)
            .execute(&self.pool)
            .await
            .map_err(storage)?;
        Ok(deleted.rows_affected() > 0)
    }
}

#[cfg(test)]
mod tests;
