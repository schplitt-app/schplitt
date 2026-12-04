//! The gateway's HTTP API: `POST /v1/notifications` (ADR 0008)
//! and `GET /healthz`.

use std::net::{IpAddr, Ipv6Addr};
use std::sync::Arc;
use std::time::Duration;

use axum::body::Bytes;
use axum::extract::{DefaultBodyLimit, FromRequestParts, State};
use axum::http::request::Parts;
use axum::http::{HeaderValue, StatusCode, header};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use serde_json::json;

use crate::client_address::ClientAddress;
use crate::notification::{NotificationRequest, NotificationResponse, Outcome};
use crate::push_dispatcher::PushDispatcher;
use crate::sender_limits::{Sender, SenderLimits};
use crate::server_keys::ServerKeys;

/// A full request of 100 notifications has about 300 KB.
const MAX_BODY_BYTES: usize = 512 * 1024;

/// How long a request may take. Servers wait 30 seconds; notifications
/// not sent by then fail, so they still get their answer.
const REQUEST_DEADLINE: Duration = Duration::from_secs(20);

#[derive(Clone)]
pub struct GatewayState {
    pub dispatcher: Arc<PushDispatcher>,
    pub keys: Arc<ServerKeys>,
    /// Whether servers without a key may send.
    pub allow_anonymous: bool,
    pub limits: Arc<SenderLimits>,
    pub client_address: ClientAddress,
}

pub fn router(state: GatewayState) -> Router {
    Router::new()
        .route("/v1/notifications", post(send_notifications))
        .layer(DefaultBodyLimit::max(MAX_BODY_BYTES))
        .route("/healthz", get(|| async { "ok" }))
        .with_state(state)
}

/// An RFC 9457 problem, as the server writes them.
fn problem(status: StatusCode, code: &str, detail: &str) -> Response {
    let body = json!({
        "type": "about:blank",
        "title": status.canonical_reason().unwrap_or("Error"),
        "status": status.as_u16(),
        "code": code,
        "detail": detail,
    });
    let mut response = (status, Json(body)).into_response();
    response.headers_mut().insert(
        header::CONTENT_TYPE,
        HeaderValue::from_static("application/problem+json"),
    );
    response
}

/// Who sent the request, from its key or address.
struct Identified(Sender);

impl FromRequestParts<GatewayState> for Identified {
    type Rejection = Response;

    fn from_request_parts(
        parts: &mut Parts,
        state: &GatewayState,
    ) -> impl Future<Output = Result<Self, Self::Rejection>> + Send {
        let identified = identify(parts, state).map(Self).map_err(|refused| {
            let unauthorized = |detail| problem(StatusCode::UNAUTHORIZED, "unauthorized", detail);
            match refused {
                Refused::NotBearer => unauthorized("the Authorization header is not a bearer key"),
                Refused::UnknownKey => unauthorized("unknown key"),
                Refused::KeyNeeded => unauthorized("this gateway needs a key"),
                Refused::NoAddress => {
                    tracing::warn!("cannot tell the address of a server without a key");
                    problem(
                        StatusCode::INTERNAL_SERVER_ERROR,
                        "no_client_address",
                        "the gateway cannot tell your address",
                    )
                }
            }
        });
        std::future::ready(identified)
    }
}

/// Why a request was not let in.
enum Refused {
    NotBearer,
    UnknownKey,
    KeyNeeded,
    NoAddress,
}

fn identify(parts: &Parts, state: &GatewayState) -> Result<Sender, Refused> {
    if let Some(value) = parts.headers.get(header::AUTHORIZATION) {
        let key = value
            .to_str()
            .ok()
            .and_then(|value| value.split_once(' '))
            // The scheme's case does not matter (RFC 9110).
            .filter(|(scheme, _)| scheme.eq_ignore_ascii_case("bearer"))
            .map(|(_, key)| key)
            .ok_or(Refused::NotBearer)?;
        // A wrong key never falls back to anonymous: its server should
        // learn that the key is wrong.
        let name = state.keys.identify(key.trim()).ok_or(Refused::UnknownKey)?;
        return Ok(Sender::Server(name.to_owned()));
    }
    if !state.allow_anonymous {
        return Err(Refused::KeyNeeded);
    }
    let address = state.client_address.of(parts).ok_or(Refused::NoAddress)?;
    Ok(Sender::Anonymous(network(address)))
}

/// What counts as one sender without a key: an IPv4 address, or the /64
/// network of an IPv6 address, since one host usually has a whole /64.
fn network(address: IpAddr) -> IpAddr {
    match address {
        IpAddr::V4(_) => address,
        IpAddr::V6(v6) => v6.to_ipv4_mapped().map_or_else(
            || {
                let [a, b, c, d, ..] = v6.segments();
                IpAddr::V6(Ipv6Addr::new(a, b, c, d, 0, 0, 0, 0))
            },
            IpAddr::V4,
        ),
    }
}

async fn send_notifications(
    State(state): State<GatewayState>,
    Identified(sender): Identified,
    body: Bytes,
) -> Response {
    let request: NotificationRequest = match serde_json::from_slice(&body) {
        Ok(request) => request,
        Err(error) => {
            return problem(
                StatusCode::BAD_REQUEST,
                "malformed_request",
                &error.to_string(),
            );
        }
    };
    if let Err(error) = request.validate() {
        return problem(
            StatusCode::UNPROCESSABLE_ENTITY,
            "invalid_request",
            &error.to_string(),
        );
    }
    let deadline = tokio::time::Instant::now() + REQUEST_DEADLINE;
    // Notifications the gateway cannot deliver fail without counting.
    let allowed: Vec<Option<bool>> = request
        .notifications
        .iter()
        .map(|notification| {
            state
                .dispatcher
                .reaches(notification.transport)
                .then(|| state.limits.allow(&sender))
        })
        .collect();
    let to_send: Vec<_> = request
        .notifications
        .iter()
        .zip(&allowed)
        .filter_map(|(notification, allowed)| (*allowed == Some(true)).then_some(notification))
        .collect();
    if to_send.is_empty() && allowed.contains(&Some(false)) {
        let mut response = problem(
            StatusCode::TOO_MANY_REQUESTS,
            "rate_limited",
            "too many notifications; try again in a minute",
        );
        response
            .headers_mut()
            .insert(header::RETRY_AFTER, HeaderValue::from_static("60"));
        return response;
    }
    let mut sent = state.dispatcher.send(&to_send, deadline).await.into_iter();
    let results: Vec<Outcome> = allowed
        .iter()
        .map(|allowed| match allowed {
            Some(true) => sent.next().unwrap_or(Outcome::Failed),
            Some(false) => Outcome::RateLimited,
            None => Outcome::Failed,
        })
        .collect();
    log(&sender, &results);
    Json(NotificationResponse { results }).into_response()
}

/// Counts per outcome; servers without a key are not named, since their
/// address could be a person's.
fn log(sender: &Sender, results: &[Outcome]) {
    let count = |wanted: Outcome| results.iter().filter(|o| **o == wanted).count();
    let server = match sender {
        Sender::Server(name) => name.as_str(),
        Sender::Anonymous(_) => "(no key)",
    };
    tracing::info!(
        server,
        sent = count(Outcome::Sent),
        unreachable = count(Outcome::Unreachable),
        failed = count(Outcome::Failed),
        rate_limited = count(Outcome::RateLimited),
        "delivered notifications"
    );
}

#[cfg(test)]
mod tests;
