//! `GET /api/v1/push-config`: how this server delivers notifications, so
//! the app registers a device it can reach (ADR 0008).

use axum::Json;
use axum::extract::State;
use domain::Transport;
use serde::Serialize;
use utoipa::ToSchema;

use crate::extractors::CurrentUser;
use crate::problem_details::ProblemBody;
use crate::routes::device::TransportDto;
use crate::state::AppState;

/// What the composition root knows about push delivery.
#[derive(Debug, Clone)]
pub struct PushConfig {
    /// The transports the server delivers to; FCM and APNs need a push
    /// gateway.
    pub transports: Vec<Transport>,
    /// The server's VAPID public key in base64url.
    pub vapid_public_key: String,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PushConfigResponse {
    /// The transports this server delivers to. Devices of other
    /// transports may register but get no notifications.
    pub transports: Vec<TransportDto>,
    /// The server's VAPID public key (RFC 8292): an uncompressed P-256
    /// point in base64url without padding. UnifiedPush apps pass it to
    /// their distributor when they register. It never changes.
    #[schema(example = "BOr1...")]
    pub vapid_public_key: String,
}

/// How this server delivers push notifications.
#[utoipa::path(
    get,
    path = "/push-config",
    tag = "devices",
    operation_id = "getPushConfig",
    responses(
        (status = OK, description = "How notifications are delivered", body = PushConfigResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_push_config(
    State(state): State<AppState>,
    CurrentUser(_): CurrentUser,
) -> Json<PushConfigResponse> {
    Json(PushConfigResponse {
        transports: state
            .push
            .transports
            .iter()
            .copied()
            .map(TransportDto::from)
            .collect(),
        vapid_public_key: state.push.vapid_public_key.clone(),
    })
}
