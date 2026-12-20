//! `GET /api/v1/server-info`: what a bug report needs to know about the
//! server. The clients show it under "About".

use axum::Json;
use serde::Serialize;
use utoipa::ToSchema;

use crate::extractors::CurrentUser;
use crate::problem_details::ProblemBody;

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct ServerInfoResponse {
    /// The server's version, for people to read; clients must not derive
    /// from it what the server can do.
    #[schema(example = "0.1.0")]
    pub version: String,
}

/// The server's version.
#[utoipa::path(
    get,
    path = "/server-info",
    tag = "server",
    operation_id = "getServerInfo",
    responses(
        (status = OK, description = "The server's version", body = ServerInfoResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_server_info(CurrentUser(_): CurrentUser) -> Json<ServerInfoResponse> {
    Json(ServerInfoResponse {
        version: env!("CARGO_PKG_VERSION").to_owned(),
    })
}
