//! `GET /api/v1/auth-config`: where the app signs in. The app only knows
//! the server's URL; this tells it the identity provider and client to use
//! for the authorization code flow with PKCE (ADR 0002).

use std::collections::BTreeMap;

use application::ports::{AccountAction, AccountActions};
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
    /// What users can change about their account at the provider.
    pub actions: AccountActions,
    /// The provider's page for everything else about the account
    /// (`OIDC_ACCOUNT_URL`).
    pub account_url: Option<String>,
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
    /// The same to change the password, or to set the first one.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(example = json!({"kc_action": "UPDATE_PASSWORD"}))]
    pub change_password_parameters: Option<BTreeMap<String, String>>,
    /// The same to change the e-mail address.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(example = json!({"kc_action": "UPDATE_EMAIL"}))]
    pub change_email_parameters: Option<BTreeMap<String, String>>,
    /// The same to add an authenticator app for one-time codes.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(example = json!({"kc_action": "CONFIGURE_TOTP"}))]
    pub add_totp_parameters: Option<BTreeMap<String, String>>,
    /// The provider's own page to manage the account, for what the server
    /// offers no parameters for. Left out if the server names none.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(example = "https://auth.example.com/auth/v1/account")]
    pub account_url: Option<String>,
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
    let parameters = |action| {
        config
            .actions
            .parameters(action)
            .map(|parameters| parameters.pairs().iter().cloned().collect())
    };
    Json(AuthConfigResponse {
        issuer: config.issuer.clone(),
        client_id: config.client_id.clone(),
        scopes: config.scopes.clone(),
        resource_indicator: config.resource_indicator,
        add_passkey_parameters: parameters(AccountAction::AddPasskey),
        change_password_parameters: parameters(AccountAction::ChangePassword),
        change_email_parameters: parameters(AccountAction::ChangeEmail),
        add_totp_parameters: parameters(AccountAction::AddTotp),
        account_url: config.account_url.clone(),
    })
}
