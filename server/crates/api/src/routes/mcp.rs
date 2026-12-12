//! `/mcp`: the Model Context Protocol endpoint through which AI apps such
//! as Claude, Gemini or Le Chat use Schplitt for their user (ADR 0012).
//!
//! The AI app signs its user in at the provider and sends an access token
//! for this endpoint alone (`aud` = `PUBLIC_URL/mcp`, scope
//! `schplitt:agent`). Its tools call the same handlers as the REST API, so
//! the use cases check permissions and input exactly as there.

mod agent_tools;
mod tool_input;

use std::sync::Arc;

use application::ports::TokenVerifier;
use axum::Json;
use axum::Router;
use axum::extract::{Request, State};
use axum::http::{HeaderValue, StatusCode, header};
use axum::middleware::{Next, from_fn_with_state};
use axum::response::{IntoResponse, Response};
use axum::routing::get;
use domain::User;
use rmcp::transport::streamable_http_server::session::never::NeverSessionManager;
use rmcp::transport::streamable_http_server::{StreamableHttpServerConfig, StreamableHttpService};
use serde::Serialize;

use crate::extractors::current_user::{bearer_token, from_bearer_token};
use crate::problem_details::Problem;
use crate::state::AppState;

pub(crate) use agent_tools::AgentTools;

/// The scope AI apps ask for; mirrors `infrastructure::oidc::AGENT_SCOPE`.
pub const AGENT_SCOPE: &str = "schplitt:agent";

/// How AI agents reach this server; `None` in [`AppState`] with `MCP=off`.
#[derive(Clone)]
pub struct AgentAccess {
    /// Checks the agents' tokens, not the app's.
    pub verifier: Arc<dyn TokenVerifier>,
    /// The provider that issues them.
    pub issuer: String,
    /// `PUBLIC_URL/mcp`, the tokens' audience.
    pub resource: String,
}

impl AgentAccess {
    fn metadata_url(&self) -> String {
        let (origin, path) = split_resource(&self.resource);
        format!("{origin}/.well-known/oauth-protected-resource{path}")
    }
}

/// `https://example.com/mcp` → (`https://example.com`, `/mcp`).
fn split_resource(resource: &str) -> (&str, &str) {
    let after_scheme = resource.find("://").map_or(0, |index| index + 3);
    match resource[after_scheme..].find('/') {
        Some(index) => resource.split_at(after_scheme + index),
        None => (resource, ""),
    }
}

/// The user behind the agent's token, put into the request by
/// [`require_agent`].
#[derive(Clone)]
pub(crate) struct AgentUser(pub User);

/// The endpoint and its Protected Resource Metadata (RFC 9728), where AI
/// apps learn which provider to sign in at. With `MCP=off` both are 404.
pub(crate) fn routes(state: &AppState) -> Router<AppState> {
    let Some(agents) = &state.agents else {
        return Router::new()
            .route(
                "/mcp",
                axum::routing::any(|| async { Problem::not_found() }),
            )
            .route(
                "/.well-known/oauth-protected-resource/mcp",
                axum::routing::any(|| async { Problem::not_found() }),
            );
    };
    let (_, path) = split_resource(&agents.resource);
    let host = url::Url::parse(&agents.resource)
        .ok()
        .and_then(|url| url.host_str().map(str::to_owned));
    let tools_state = state.clone();
    let service = StreamableHttpService::new(
        move || Ok(AgentTools::new(tools_state.clone())),
        Arc::new(NeverSessionManager::default()),
        StreamableHttpServerConfig::default()
            .with_legacy_session_mode(false)
            .with_json_response(true)
            .with_sse_keep_alive(None)
            .with_allowed_hosts(host),
    );
    // `route_layer` covers only the endpoint; the metadata stays public.
    Router::new()
        .route_service(path, service)
        .route_layer(from_fn_with_state(state.clone(), require_agent))
        .route(
            &format!("/.well-known/oauth-protected-resource{path}"),
            get(protected_resource_metadata),
        )
}

/// RFC 9728 metadata of the MCP endpoint.
#[derive(Serialize)]
struct ResourceMetadata<'a> {
    resource: &'a str,
    authorization_servers: [&'a str; 1],
    scopes_supported: [&'static str; 1],
    bearer_methods_supported: [&'static str; 1],
    resource_name: &'static str,
}

async fn protected_resource_metadata(State(state): State<AppState>) -> Response {
    let Some(agents) = &state.agents else {
        return Problem::not_found().into_response();
    };
    Json(ResourceMetadata {
        resource: &agents.resource,
        authorization_servers: [&agents.issuer],
        scopes_supported: [AGENT_SCOPE],
        bearer_methods_supported: ["header"],
        resource_name: "Schplitt",
    })
    .into_response()
}

/// Lets only requests with a valid agent token reach the endpoint. A
/// missing or invalid token gets the challenge
/// that tells AI apps where to sign in (MCP authorization, RFC 9728).
async fn require_agent(
    State(state): State<AppState>,
    mut request: Request,
    next: Next,
) -> Response {
    let Some(agents) = state.agents.clone() else {
        return Problem::not_found().into_response();
    };
    let Some(token) = bearer_token(request.headers()).map(str::to_owned) else {
        return challenge(&agents, None);
    };
    let user = match from_bearer_token(agents.verifier.as_ref(), &token, &state).await {
        Ok(user) => user,
        Err(problem) if problem.status() == StatusCode::UNAUTHORIZED => {
            return challenge(&agents, Some("invalid_token"));
        }
        Err(problem) => return problem.into_response(),
    };
    if !state.account_approval.may_use(&user) {
        return Problem::account_pending().into_response();
    }
    request.extensions_mut().insert(AgentUser(user));
    next.run(request).await
}

/// 401 with `WWW-Authenticate: Bearer resource_metadata=…, scope=…`.
fn challenge(agents: &AgentAccess, error: Option<&str>) -> Response {
    let error = error.map_or_else(String::new, |error| format!(r#", error="{error}""#));
    let value = format!(
        r#"Bearer resource_metadata="{}", scope="{AGENT_SCOPE}"{error}"#,
        agents.metadata_url()
    );
    let mut response = Problem::unauthenticated().into_response();
    if let Ok(value) = HeaderValue::from_str(&value) {
        response
            .headers_mut()
            .insert(header::WWW_AUTHENTICATE, value);
    }
    response
}

#[cfg(test)]
mod tests;
