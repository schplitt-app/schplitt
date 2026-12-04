//! `/api/v1/devices`: app installations that receive push notifications,
//! and what they are notified about (ADR 0008).

use application::ports::Registration;
use application::use_cases::DeviceError;
use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use base64::Engine;
use base64::alphabet::URL_SAFE;
use base64::engine::{DecodePaddingMode, GeneralPurpose, GeneralPurposeConfig};
use domain::{
    Device, DeviceId, NotificationSettings, PushAddress, PushAddressError, Transport, WebPushKeys,
};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, JsonBody, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::state::AppState;

/// Web Push keys come in base64url, with or without padding (RFC 8291).
const BASE64URL: GeneralPurpose = GeneralPurpose::new(
    &URL_SAFE,
    GeneralPurposeConfig::new().with_decode_padding_mode(DecodePaddingMode::Indifferent),
);

/// How notifications reach the device.
#[derive(Debug, Clone, Copy, Serialize, Deserialize, ToSchema)]
pub enum TransportDto {
    /// Firebase Cloud Messaging (Android, `play` flavor).
    #[serde(rename = "fcm")]
    Fcm,
    /// Apple Push Notification service.
    #[serde(rename = "apns")]
    Apns,
    /// APNs for development builds of the iOS app.
    #[serde(rename = "apns_sandbox")]
    ApnsSandbox,
    /// UnifiedPush with Web Push (`foss` flavor).
    #[serde(rename = "unifiedpush")]
    UnifiedPush,
}

impl From<TransportDto> for Transport {
    fn from(transport: TransportDto) -> Self {
        match transport {
            TransportDto::Fcm => Self::Fcm,
            TransportDto::Apns => Self::Apns,
            TransportDto::ApnsSandbox => Self::ApnsSandbox,
            TransportDto::UnifiedPush => Self::UnifiedPush,
        }
    }
}

impl From<Transport> for TransportDto {
    fn from(transport: Transport) -> Self {
        match transport {
            Transport::Fcm => Self::Fcm,
            Transport::Apns => Self::Apns,
            Transport::ApnsSandbox => Self::ApnsSandbox,
            Transport::UnifiedPush => Self::UnifiedPush,
        }
    }
}

/// The keys the UnifiedPush connector generated (RFC 8291).
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct WebPushKeysRequest {
    /// The device's P-256 public key, uncompressed, in base64url.
    pub p256dh: String,
    /// The device's 16-byte authentication secret, in base64url.
    pub auth: String,
}

#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct RegisterDeviceRequest {
    pub transport: TransportDto,
    /// The FCM or APNs token, or the UnifiedPush endpoint (an HTTPS URL).
    pub token: String,
    /// Only and always for `unifiedpush`.
    pub web_push_keys: Option<WebPushKeysRequest>,
}

/// The kinds of events the device is notified about. It is only
/// notified about expenses and payments its user takes part in, never
/// about what the user did themselves, and not from groups they muted.
#[expect(
    clippy::struct_excessive_bools,
    reason = "one switch per kind of event"
)]
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct UpdateDeviceNotificationsRequest {
    /// Someone recorded an expense.
    pub new_expenses: bool,
    /// Someone changed or deleted an expense.
    pub changed_expenses: bool,
    /// Someone recorded, changed or deleted a payment.
    pub payments: bool,
    /// Someone joined one of the user's groups through an invite.
    pub new_members: bool,
    /// Someone asks the user to pay what they owe.
    pub payment_reminders: bool,
}

#[expect(
    clippy::struct_excessive_bools,
    reason = "one switch per kind of event"
)]
#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct DeviceNotificationsResponse {
    pub new_expenses: bool,
    pub changed_expenses: bool,
    pub payments: bool,
    pub new_members: bool,
    pub payment_reminders: bool,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct DeviceResponse {
    pub id: Uuid,
    pub transport: TransportDto,
    pub notifications: DeviceNotificationsResponse,
}

/// Register the device for push notifications, or give it a new token.
#[utoipa::path(
    put,
    path = "/devices/{deviceId}",
    tag = "devices",
    operation_id = "registerDevice",
    params(("deviceId" = Uuid, Path, description = "The ID the app chose for itself, a UUIDv7")),
    request_body = RegisterDeviceRequest,
    responses(
        (status = CREATED, description = "The device is registered, with every kind of notification on", body = DeviceResponse),
        (status = OK, description = "The device has its new token and keeps its settings", body = DeviceResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = CONFLICT, description = "`id_taken`: another user has a device with this ID", body = ProblemBody, content_type = "application/problem+json"),
        (status = UNPROCESSABLE_ENTITY, description = "`invalid_id`, `invalid_push_token`, `invalid_push_endpoint` or `invalid_web_push_keys`", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn register_device(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(device_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<RegisterDeviceRequest>,
) -> Result<Response, Problem> {
    if device_id.get_version_num() != 7 {
        return Err(Problem::invalid(
            "invalid_id",
            "Devices need a UUIDv7 as their ID.",
        ));
    }
    let address = request.address()?;
    let registration = state
        .devices
        .register
        .execute(user.id, DeviceId::from_uuid(device_id), &address)
        .await
        .map_err(problem)?;
    Ok(match registration {
        Registration::Created(device) => {
            (StatusCode::CREATED, Json(DeviceResponse::from(device))).into_response()
        }
        Registration::Updated(device) => Json(DeviceResponse::from(device)).into_response(),
    })
}

/// One of the user's devices.
#[utoipa::path(
    get,
    path = "/devices/{deviceId}",
    tag = "devices",
    operation_id = "getDevice",
    params(("deviceId" = Uuid, Path, description = "The device's ID")),
    responses(
        (status = OK, description = "The device", body = DeviceResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "The user has no such device", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_device(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(device_id): PathParams<Uuid>,
) -> Result<Json<DeviceResponse>, Problem> {
    let device = state
        .devices
        .get
        .execute(user.id, DeviceId::from_uuid(device_id))
        .await
        .map_err(problem)?;
    Ok(Json(device.into()))
}

/// Stop notifying the device, e.g. when the app signs out.
#[utoipa::path(
    delete,
    path = "/devices/{deviceId}",
    tag = "devices",
    operation_id = "deleteDevice",
    params(("deviceId" = Uuid, Path, description = "The device's ID")),
    responses(
        (status = NO_CONTENT, description = "The device is no longer notified"),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "The user has no such device", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn delete_device(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(device_id): PathParams<Uuid>,
) -> Result<StatusCode, Problem> {
    state
        .devices
        .delete
        .execute(user.id, DeviceId::from_uuid(device_id))
        .await
        .map_err(problem)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Choose what the device is notified about.
#[utoipa::path(
    put,
    path = "/devices/{deviceId}/notifications",
    tag = "devices",
    operation_id = "updateDeviceNotifications",
    params(("deviceId" = Uuid, Path, description = "The device's ID")),
    request_body = UpdateDeviceNotificationsRequest,
    responses(
        (status = OK, description = "The device with its new settings", body = DeviceResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "The user has no such device", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn update_device_notifications(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams(device_id): PathParams<Uuid>,
    JsonBody(request): JsonBody<UpdateDeviceNotificationsRequest>,
) -> Result<Json<DeviceResponse>, Problem> {
    let settings = NotificationSettings {
        new_expenses: request.new_expenses,
        changed_expenses: request.changed_expenses,
        payments: request.payments,
        new_members: request.new_members,
        payment_reminders: request.payment_reminders,
    };
    let device = state
        .devices
        .update_notifications
        .execute(user.id, DeviceId::from_uuid(device_id), settings)
        .await
        .map_err(problem)?;
    Ok(Json(device.into()))
}

impl RegisterDeviceRequest {
    fn address(&self) -> Result<PushAddress, Problem> {
        let keys = self
            .web_push_keys
            .as_ref()
            .map(|keys| {
                let decode = |key: &str| BASE64URL.decode(key).map_err(|_| invalid_keys());
                WebPushKeys::new(&decode(&keys.p256dh)?, &decode(&keys.auth)?)
                    .map_err(|_| invalid_keys())
            })
            .transpose()?;
        PushAddress::new(self.transport.into(), &self.token, keys).map_err(|error| match error {
            PushAddressError::InvalidToken => Problem::invalid(
                "invalid_push_token",
                "FCM tokens are printable ASCII, APNs tokens hexadecimal, up to 2048 characters.",
            ),
            PushAddressError::InvalidEndpoint => Problem::invalid(
                "invalid_push_endpoint",
                "UnifiedPush endpoints are HTTPS URLs without credentials or fragment, \
                 up to 2048 characters.",
            ),
            PushAddressError::InvalidKeys | PushAddressError::KeysMismatch => invalid_keys(),
        })
    }
}

fn invalid_keys() -> Problem {
    Problem::invalid(
        "invalid_web_push_keys",
        "`unifiedpush` needs `webPushKeys`: a 65-byte uncompressed P-256 key and a 16-byte \
         secret in base64url. Other transports take none.",
    )
}

impl From<Device> for DeviceResponse {
    fn from(device: Device) -> Self {
        Self {
            id: device.id.as_uuid(),
            transport: device.address.transport().into(),
            notifications: DeviceNotificationsResponse {
                new_expenses: device.notifications.new_expenses,
                changed_expenses: device.notifications.changed_expenses,
                payments: device.notifications.payments,
                new_members: device.notifications.new_members,
                payment_reminders: device.notifications.payment_reminders,
            },
        }
    }
}

fn problem(error: DeviceError) -> Problem {
    match error {
        DeviceError::NotFound => Problem::not_found(),
        DeviceError::IdTaken => Problem::conflict(
            "id_taken",
            "Another user has a device with this ID; choose a new one.",
        ),
        DeviceError::Storage(error) => {
            // Only the messages: the database's details name the failing
            // row, with the device's token and keys.
            let mut messages = error.to_string();
            let mut source = std::error::Error::source(&error);
            while let Some(cause) = source {
                messages = format!("{messages}: {cause}");
                source = cause.source();
            }
            tracing::error!(error = %messages, "cannot access the devices");
            Problem::internal()
        }
    }
}
