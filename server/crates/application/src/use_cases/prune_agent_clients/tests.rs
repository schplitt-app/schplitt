//! Unit tests for deleting the clients of AI apps nobody connected.

use std::sync::Arc;

use chrono::TimeDelta;
use domain::UserId;
use uuid::Uuid;

use super::*;
use crate::testing::{FakeAgentClientRegistry, InMemoryAgents};

const WEEK: TimeDelta = TimeDelta::days(7);

fn setup() -> (
    Arc<InMemoryAgents>,
    Arc<FakeAgentClientRegistry>,
    PruneAgentClients,
) {
    let agents = Arc::new(InMemoryAgents::default());
    let registry = Arc::new(FakeAgentClientRegistry::default());
    let prune = PruneAgentClients::new(agents.clone(), registry.clone(), WEEK.to_std().unwrap());
    (agents, registry, prune)
}

#[tokio::test]
async fn deletes_clients_nobody_connected_after_the_grace_period() {
    let (agents, registry, prune) = setup();
    registry.register("spam");
    registry.register("connected");
    agents.approved(UserId::from_uuid(Uuid::from_u128(1)), "connected", "Helper");

    // Noted now, deleted only a week later.
    assert_eq!(prune.execute().await.unwrap(), 0);
    agents.age_unused(WEEK);
    assert_eq!(prune.execute().await.unwrap(), 1);
    assert_eq!(registry.deleted(), ["spam"]);
    // Gone, it is not noted any more.
    agents.age_unused(WEEK);
    assert_eq!(prune.execute().await.unwrap(), 0);
}

#[tokio::test]
async fn a_client_a_user_connects_starts_again() {
    let (agents, registry, prune) = setup();
    registry.register("late");
    prune.execute().await.unwrap();
    agents.age_unused(WEEK);
    let alice = UserId::from_uuid(Uuid::from_u128(1));
    agents.approved(alice, "late", "Helper");
    assert_eq!(prune.execute().await.unwrap(), 0);
    assert_eq!(registry.deleted(), Vec::<String>::new());
}

#[tokio::test]
async fn keeps_clients_someone_is_signed_in_with_and_goes_on_after_failures() {
    let (agents, registry, prune) = setup();
    for client in ["a", "b", "c"] {
        registry.register(client);
    }
    registry.sign_in("a");
    registry.refuse_delete("b");
    prune.execute().await.unwrap();
    agents.age_unused(WEEK);
    assert_eq!(prune.execute().await.unwrap(), 1);
    assert_eq!(registry.deleted(), ["c"]);
}
