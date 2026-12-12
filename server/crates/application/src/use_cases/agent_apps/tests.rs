//! Unit tests for AI apps that sign in for a user.

use std::sync::Arc;

use domain::{AgentAppStatus, UserId};
use uuid::Uuid;

use super::*;
use crate::testing::{FixedAgentDirectory, InMemoryAgents};

const CLAUDE: &str = "https://claude.ai/oauth/mcp-oauth-client-metadata";
const REGISTERED: &str = "06871b85-6396-4a2e-8983-e41e45767ac9";

fn alice() -> UserId {
    UserId::from_uuid(Uuid::from_u128(1))
}

fn bob() -> UserId {
    UserId::from_uuid(Uuid::from_u128(2))
}

fn setup() -> (
    Arc<InMemoryAgents>,
    Arc<FixedAgentDirectory>,
    AuthorizeAgentApp,
) {
    let agents = Arc::new(InMemoryAgents::default());
    let directory = Arc::new(FixedAgentDirectory::default());
    let authorize = AuthorizeAgentApp::new(agents.clone(), directory.clone());
    (agents, directory, authorize)
}

#[tokio::test]
async fn a_new_app_waits_for_the_user_with_what_the_provider_tells() {
    let (agents, directory, authorize) = setup();
    directory.add(REGISTERED, "Helper", "helper.example");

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
    let decide = DecideAgentApp::new(agents.clone());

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
    DecideAgentApp::new(agents.clone())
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
