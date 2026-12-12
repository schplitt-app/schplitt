//! `/mcp`: the Model Context Protocol endpoint through which AI apps such
//! as Claude, Gemini or Le Chat use Schplitt for their user (ADR 0012).
//!
//! The AI app signs its user in at the provider and sends an access token
//! for this endpoint alone (`aud` = `PUBLIC_URL/mcp`, scope
//! `schplitt:agent`); clients without OAuth send an agent key the user
//! created. Any app may sign in, but its tools answer only once the user
//! approved it in Schplitt. They call the same handlers as the REST API,
//! so the use cases check permissions and input exactly as there, and
//! within the access levels of the user and the group.

mod agent_tools;
mod tool_input;

use std::sync::Arc;

use application::ports::AgentTokenVerifier;
use axum::Json;
use axum::Router;
use axum::extract::{Request, State};
use axum::http::{HeaderValue, StatusCode, header};
use axum::middleware::{Next, from_fn_with_state};
use axum::response::{IntoResponse, Response};
use axum::routing::get;
use domain::{AGENT_KEY_PREFIX, ActingAgent, AgentApp, User};
use rmcp::transport::streamable_http_server::session::never::NeverSessionManager;
use rmcp::transport::streamable_http_server::{StreamableHttpServerConfig, StreamableHttpService};
use serde::Serialize;

use crate::extractors::current_user::{auth_problem, bearer_token, identify};
use crate::problem_details::Problem;
use crate::state::AppState;

pub(crate) use agent_tools::AgentTools;

/// The scope AI apps ask for; mirrors `infrastructure::oidc::AGENT_SCOPE`.
pub const AGENT_SCOPE: &str = "schplitt:agent";

/// How AI agents reach this server; `None` in [`AppState`] with `MCP=off`.
#[derive(Clone)]
pub struct AgentEndpoint {
    /// Checks the agents' tokens, not the app's.
    pub verifier: Arc<dyn AgentTokenVerifier>,
    /// The provider that issues them.
    pub issuer: String,
    /// `PUBLIC_URL/mcp`, the tokens' audience.
    pub resource: String,
}

impl AgentEndpoint {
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

/// Who calls, put into the request by [`require_agent`]: the user, and the
/// AI app as the user decided about it; `None` for an agent key, which the
/// user created and so let in.
#[derive(Clone)]
pub(crate) struct AgentCaller {
    pub user: User,
    pub app: Option<AgentApp>,
}

impl AgentCaller {
    /// What the caller's changes come through, for the activity log.
    pub(crate) fn acting(&self) -> ActingAgent {
        self.app.as_ref().map_or(ActingAgent::Key, ActingAgent::app)
    }
}

/// The endpoint and its Protected Resource Metadata (RFC 9728), where AI
/// apps learn which provider to sign in at. With `MCP=off` both are 404.
pub(crate) fn routes(state: &AppState) -> Router<AppState> {
    let Some(agents) = &state.agent_endpoint else {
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
    let Some(agents) = &state.agent_endpoint else {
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

/// Lets only requests with a valid agent token or key reach the endpoint.
/// A missing or invalid one gets the challenge that tells AI apps where to
/// sign in (MCP authorization, RFC 9728). An app the user has not approved
/// gets through, so it can tell the user where to approve it; its tools
/// refuse to work until then.
async fn require_agent(
    State(state): State<AppState>,
    mut request: Request,
    next: Next,
) -> Response {
    let Some(endpoint) = state.agent_endpoint.clone() else {
        return Problem::not_found().into_response();
    };
    let Some(token) = bearer_token(request.headers()).map(str::to_owned) else {
        return challenge(&endpoint, None);
    };
    let caller = if token.starts_with(AGENT_KEY_PREFIX) {
        key_caller(&state, &token).await
    } else {
        app_caller(&state, &endpoint, &token).await
    };
    let caller = match caller {
        Ok(caller) => caller,
        Err(problem) if problem.status() == StatusCode::UNAUTHORIZED => {
            return challenge(&endpoint, Some("invalid_token"));
        }
        Err(problem) => return problem.into_response(),
    };
    if !state.account_approval.may_use(&caller.user) {
        return Problem::account_pending().into_response();
    }
    request.extensions_mut().insert(caller);
    next.run(request).await
}

/// The owner of a live agent key.
async fn key_caller(state: &AppState, token: &str) -> Result<AgentCaller, Problem> {
    let user = state
        .agents
        .identify_key
        .execute(token)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot look up the agent key");
            Problem::internal()
        })?
        .ok_or_else(Problem::invalid_token)?;
    Ok(AgentCaller { user, app: None })
}

/// The user an AI app signed in for, and the app, recorded the first time.
async fn app_caller(
    state: &AppState,
    endpoint: &AgentEndpoint,
    token: &str,
) -> Result<AgentCaller, Problem> {
    let identity = endpoint
        .verifier
        .verify(token)
        .await
        .map_err(auth_problem)?;
    let user = identify(&identity.user, state).await?;
    let app = state
        .agents
        .authorize_app
        .execute(user.id, &identity.client_id)
        .await
        .map_err(|error| {
            tracing::error!(error = ?error, "cannot look up the AI app");
            Problem::internal()
        })?;
    Ok(AgentCaller {
        user,
        app: Some(app),
    })
}

/// 401 with `WWW-Authenticate: Bearer resource_metadata=…, scope=…`.
fn challenge(agents: &AgentEndpoint, error: Option<&str>) -> Response {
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
