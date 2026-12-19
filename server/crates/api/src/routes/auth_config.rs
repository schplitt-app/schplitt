//! `GET /api/v1/auth-config`: where the app signs in. The app only knows
//! the server's URL; this tells it the identity provider and client to use
//! for the authorization code flow with PKCE (ADR 0002).

use std::collections::BTreeMap;

use application::ports::AuthorizationParameters;
use axum::Json;
use axum::extract::State;
use serde::Serialize;
use utoipa::ToSchema;

use crate::state::AppState;

/// What the composition root knows about the app's sign-in.
#[derive(Debug, Clone)]
pub struct AppSignInConfig {
    /// The OIDC issuer; its discovery document lives below it.
    pub issuer: String,
    /// The app's public client.
    pub client_id: String,
    /// The scopes the app requests, `openid` among them.
    pub scopes: Vec<String>,
    /// Whether the app names the server as `resource` (RFC 8707), so that
    /// providers with resource indicators put it into `aud` (ADR 0002).
    pub resource_indicator: bool,
    /// What makes the provider offer to add a passkey; `None` if it is not
    /// set up (`OIDC_ADD_PASSKEY_PARAMS`).
    pub add_passkey: Option<AuthorizationParameters>,
}

#[derive(Debug, Serialize, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct AuthConfigResponse {
    /// The OIDC issuer. The app reads
    /// `<issuer>/.well-known/openid-configuration` and signs in there.
    #[schema(example = "https://auth.example.com/realms/schplitt")]
    pub issuer: String,
    /// The app's public client at the issuer.
    #[schema(example = "schplitt-app")]
    pub client_id: String,
    /// The scopes to request. `offline_access` keeps the app signed in
    /// while it is not used.
    #[schema(example = json!(["openid", "profile", "email", "offline_access"]))]
    pub scopes: Vec<String>,
    /// Whether to send the server's own URL, as the app knows it, as
    /// `resource` (RFC 8707) when signing in, for providers that put it
    /// into the access token's `aud` that way (ADR 0002). The app checks
    /// `aud` either way (ADR 0002).
    pub resource_indicator: bool,
    /// Parameters to add to an authorization request that lets the user
    /// add a passkey at the provider. Left out if this server has not set
    /// that up; clients then do not offer it.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(example = json!({"kc_action": "webauthn-register-passwordless"}))]
    pub add_passkey_parameters: Option<BTreeMap<String, String>>,
}

/// Where the app signs in.
#[utoipa::path(
    get,
    path = "/auth-config",
    tag = "auth",
    operation_id = "getAuthConfig",
    security(()),
    responses(
        (status = OK, description = "Issuer, client and scopes for the app's sign-in", body = AuthConfigResponse),
    ),
)]
pub(crate) async fn get_auth_config(State(state): State<AppState>) -> Json<AuthConfigResponse> {
    let config = &state.app_sign_in;
    Json(AuthConfigResponse {
        issuer: config.issuer.clone(),
        client_id: config.client_id.clone(),
        scopes: config.scopes.clone(),
        resource_indicator: config.resource_indicator,
        add_passkey_parameters: config
            .add_passkey
            .as_ref()
            .map(|parameters| parameters.pairs().iter().cloned().collect()),
    })
}
