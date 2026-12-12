//! Unit tests for agent keys.

use std::sync::Arc;

use domain::{AgentKeyName, UserId};
use uuid::Uuid;

use super::*;
use crate::testing::InMemoryAgents;

fn alice() -> UserId {
    UserId::from_uuid(Uuid::from_u128(1))
}

fn bob() -> UserId {
    UserId::from_uuid(Uuid::from_u128(2))
}

fn name(text: &str) -> AgentKeyName {
    AgentKeyName::parse(text).unwrap()
}

#[tokio::test]
async fn a_key_works_until_it_is_revoked() {
    let agents = Arc::new(InMemoryAgents::default());
    let (key, token) = CreateAgentKey::new(agents.clone(), 3)
        .execute(alice(), &name("Ollama"), 90)
        .await
        .unwrap();
    assert_eq!(key.name.as_str(), "Ollama");
    assert_eq!((key.expires_at - key.created_at).num_days(), 90);

    let identify = IdentifyAgentKey::new(agents.clone());
    assert_eq!(
        identify.execute(&token).await.unwrap().map(|user| user.id),
        Some(alice())
    );
    assert_eq!(
        identify.execute("schplitt_agent_guess").await.unwrap(),
        None
    );

    let revoke = RevokeAgentKey::new(agents.clone());
    assert!(matches!(
        revoke.execute(bob(), key.id).await,
        Err(AgentError::NotFound)
    ));
    revoke.execute(alice(), key.id).await.unwrap();
    assert_eq!(identify.execute(&token).await.unwrap(), None);
    assert_eq!(
        ListAgentKeys::new(agents).execute(alice()).await.unwrap(),
        Vec::new()
    );
}

#[tokio::test]
async fn keys_live_one_to_365_days_and_are_limited() {
    let agents = Arc::new(InMemoryAgents::default());
    let create = CreateAgentKey::new(agents.clone(), 3);
    for days in [0, 366] {
        assert!(matches!(
            create.execute(alice(), &name("x"), days).await,
            Err(AgentError::InvalidLifetime)
        ));
    }
    for _ in 0..3 {
        create.execute(alice(), &name("x"), 1).await.unwrap();
    }
    assert!(matches!(
        create.execute(alice(), &name("x"), 1).await,
        Err(AgentError::TooManyClients)
    ));
    // Each user has their own.
    create.execute(bob(), &name("x"), 1).await.unwrap();
}
