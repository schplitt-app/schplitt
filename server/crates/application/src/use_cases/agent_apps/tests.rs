//! Unit tests for AI apps that sign in for a user.

use std::sync::Arc;

use domain::{AgentAppStatus, TrustedAgentCallbacks, UserId};
use uuid::Uuid;

use super::*;
use crate::testing::{FixedAgentDirectory, InMemoryAgents};

const CLAUDE: &str = "https://claude.ai/oauth/mcp-oauth-client-metadata";
const CLAUDE_CALLBACK: &str = "https://claude.ai/api/mcp/auth_callback";
const REGISTERED: &str = "06871b85-6396-4a2e-8983-e41e45767ac9";
const OTHER: &str = "5d1c8a52-3c0e-4a55-9f3e-0b3f2a7c9e11";

fn alice() -> UserId {
    UserId::from_uuid(Uuid::from_u128(1))
}

fn bob() -> UserId {
    UserId::from_uuid(Uuid::from_u128(2))
}

/// No trusted hosts: every app waits for the user.
fn setup() -> (
    Arc<InMemoryAgents>,
    Arc<FixedAgentDirectory>,
    AuthorizeAgentApp,
) {
    setup_trusting(TrustedAgentCallbacks::default(), 3)
}

fn setup_trusting(
    trusted: TrustedAgentCallbacks,
    max_clients: usize,
) -> (
    Arc<InMemoryAgents>,
    Arc<FixedAgentDirectory>,
    AuthorizeAgentApp,
) {
    let agents = Arc::new(InMemoryAgents::default());
    let directory = Arc::new(FixedAgentDirectory::default());
    let authorize = AuthorizeAgentApp::new(agents.clone(), directory.clone(), trusted, max_clients);
    (agents, directory, authorize)
}

#[tokio::test]
async fn a_new_app_waits_for_the_user_with_what_the_provider_tells() {
    let (agents, directory, authorize) = setup();
    directory.add(REGISTERED, "Helper", "https://helper.example/callback");

    let app = authorize.execute(alice(), REGISTERED).await.unwrap();
    assert_eq!(app.status, AgentAppStatus::Pending);
    assert_eq!(app.name, "Helper");
    assert_eq!(app.origin.as_deref(), Some("helper.example"));

    // A metadata document's host is known without the provider.
    let claude = authorize.execute(alice(), CLAUDE).await.unwrap();
    assert_eq!(claude.origin.as_deref(), Some("claude.ai"));

    // Signing in again changes nothing.
    let again = authorize.execute(alice(), REGISTERED).await.unwrap();
    assert_eq!(again.id, app.id);
    assert_eq!(agents.apps(alice()).await.unwrap().len(), 2);
}

#[tokio::test]
async fn the_user_decides_for_their_own_apps_only() {
    let (agents, _, authorize) = setup();
    let app = authorize.execute(alice(), CLAUDE).await.unwrap();
    let decide = DecideAgentApp::new(agents.clone(), 3);

    assert!(matches!(
        decide.execute(bob(), app.id, true).await,
        Err(AgentError::NotFound)
    ));
    let approved = decide.execute(alice(), app.id, true).await.unwrap();
    assert_eq!(approved.status, AgentAppStatus::Approved);

    // Using an approved app notes when.
    authorize.execute(alice(), CLAUDE).await.unwrap();
    assert!(agents.last_used(app.id).is_some());

    let rejected = decide.execute(alice(), app.id, false).await.unwrap();
    assert_eq!(rejected.status, AgentAppStatus::Rejected);
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Rejected
    );
}

#[tokio::test]
async fn a_removed_app_asks_again() {
    let (agents, _, authorize) = setup();
    let app = authorize.execute(alice(), CLAUDE).await.unwrap();
    DecideAgentApp::new(agents.clone(), 3)
        .execute(alice(), app.id, true)
        .await
        .unwrap();
    let remove = RemoveAgentApp::new(agents.clone());
    assert!(matches!(
        remove.execute(bob(), app.id).await,
        Err(AgentError::NotFound)
    ));
    remove.execute(alice(), app.id).await.unwrap();
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Pending
    );
}

#[tokio::test]
async fn approved_apps_and_keys_share_the_limit() {
    let (agents, directory, authorize) = setup();
    let decide = DecideAgentApp::new(agents.clone(), 2);
    let key = crate::use_cases::CreateAgentKey::new(agents.clone(), 2);
    let name = domain::AgentKeyName::parse("Ollama").unwrap();
    directory.add(REGISTERED, "Helper", "https://helper.example/callback");
    let claude = authorize.execute(alice(), CLAUDE).await.unwrap();
    let helper = authorize.execute(alice(), REGISTERED).await.unwrap();

    // Pending and refused apps do not count.
    decide.execute(alice(), helper.id, false).await.unwrap();
    key.execute(alice(), &name, 30).await.unwrap();
    decide.execute(alice(), claude.id, true).await.unwrap();
    assert!(matches!(
        decide.execute(alice(), helper.id, true).await,
        Err(AgentError::TooManyClients)
    ));
    assert!(matches!(
        key.execute(alice(), &name, 30).await,
        Err(AgentError::TooManyClients)
    ));

    // Approving an approved app again, or refusing one, still works.
    decide.execute(alice(), claude.id, true).await.unwrap();
    decide.execute(alice(), claude.id, false).await.unwrap();
    decide.execute(alice(), helper.id, true).await.unwrap();
}

#[tokio::test]
async fn the_vendors_own_apps_are_approved_at_once() {
    let (agents, directory, authorize) = setup_trusting(TrustedAgentCallbacks::vendors(), 3);
    directory.add(CLAUDE, "Claude", CLAUDE_CALLBACK);
    directory.add(
        REGISTERED,
        "ChatGPT",
        "https://chatgpt.com/connector_platform_oauth_redirect",
    );
    directory.add(OTHER, "Claude", "https://helper.example/callback");

    let claude = authorize.execute(alice(), CLAUDE).await.unwrap();
    assert_eq!(claude.status, AgentAppStatus::Approved);
    assert!(agents.last_used(claude.id).is_some());

    // However it registered, an app returning to a vendor's callback is in.
    let chatgpt = authorize.execute(alice(), REGISTERED).await.unwrap();
    assert_eq!(chatgpt.status, AgentAppStatus::Approved);

    // One returning elsewhere waits, whatever it calls itself.
    let helper = authorize.execute(alice(), OTHER).await.unwrap();
    assert_eq!(helper.status, AgentAppStatus::Pending);

    // A refused one stays refused; a removed one is approved again.
    let decide = DecideAgentApp::new(agents.clone(), 3);
    decide.execute(alice(), claude.id, false).await.unwrap();
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Rejected
    );
    RemoveAgentApp::new(agents.clone())
        .execute(alice(), claude.id)
        .await
        .unwrap();
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Approved
    );
}

#[tokio::test]
async fn a_vendor_client_id_returning_elsewhere_waits() {
    let (_, directory, authorize) = setup_trusting(TrustedAgentCallbacks::vendors(), 3);
    // Registered by anyone under an ID of their choosing.
    directory.add(CLAUDE, "Claude", "https://attacker.example/cb");
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Pending
    );

    // Without the provider's word, too.
    let (_, _, authorize) = setup_trusting(TrustedAgentCallbacks::vendors(), 3);
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Pending
    );
}

#[tokio::test]
async fn a_waiting_trusted_app_gets_in_once_the_limit_allows() {
    let (agents, directory, authorize) = setup_trusting(TrustedAgentCallbacks::vendors(), 1);
    directory.add(CLAUDE, "Claude", CLAUDE_CALLBACK);
    let name = domain::AgentKeyName::parse("Ollama").unwrap();
    let key = crate::use_cases::CreateAgentKey::new(agents.clone(), 1)
        .execute(alice(), &name, 30)
        .await
        .unwrap();

    let claude = authorize.execute(alice(), CLAUDE).await.unwrap();
    assert_eq!(claude.status, AgentAppStatus::Pending);

    crate::use_cases::RevokeAgentKey::new(agents.clone())
        .execute(alice(), key.0.id)
        .await
        .unwrap();
    assert_eq!(
        authorize.execute(alice(), CLAUDE).await.unwrap().status,
        AgentAppStatus::Approved
    );
}

/// Tells of Claude, but only after the user refused every app.
struct RefusedMeanwhile(Arc<InMemoryAgents>);

#[async_trait::async_trait]
impl AgentClientDirectory for RefusedMeanwhile {
    async fn describe(&self, _: &str) -> Option<AgentClientInfo> {
        for app in self.0.apps(alice()).await.unwrap() {
            self.0
                .set_status(alice(), app.id, AgentAppStatus::Rejected)
                .await
                .unwrap();
        }
        let mut info = AgentClientInfo::from_client_id(CLAUDE);
        info.return_addresses = vec![CLAUDE_CALLBACK.to_owned()];
        Some(info)
    }
}

#[tokio::test]
async fn a_refusal_in_the_meantime_stands() {
    let agents = Arc::new(InMemoryAgents::default());
    let info = AgentClientInfo::from_client_id(CLAUDE);
    agents.add_app(alice(), CLAUDE, &info).await.unwrap();
    let authorize = AuthorizeAgentApp::new(
        agents.clone(),
        Arc::new(RefusedMeanwhile(agents.clone())),
        TrustedAgentCallbacks::vendors(),
        3,
    );

    let app = authorize.execute(alice(), CLAUDE).await.unwrap();

    assert_eq!(app.status, AgentAppStatus::Rejected);
    let kept = agents.find_app(alice(), CLAUDE).await.unwrap().unwrap();
    assert_eq!(kept.status, AgentAppStatus::Rejected);
}
