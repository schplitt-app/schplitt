//! Unit tests for what AI agents may do in a group.

use std::sync::Arc;

use domain::{AgentAccess, ExpenseId, GroupPermissions};
use uuid::Uuid;

use super::*;
use crate::ports::AgentRepository;
use crate::testing::{InMemoryAgents, Trip};

fn check(trip: &Trip, agents: &Arc<InMemoryAgents>) -> CheckAgentAccess {
    CheckAgentAccess::new(
        agents.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
    )
}

#[tokio::test]
async fn agents_change_others_entries_only_with_both_limits_allowing_it() {
    let trip = Trip::new(GroupPermissions {
        ai_access: AgentAccess::EditAll,
        ..GroupPermissions::default()
    });
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let agents = Arc::new(InMemoryAgents::default());
    for user in [trip.alice.id, trip.bob.id] {
        agents.set_access(user, AgentAccess::EditOwn).await.unwrap();
    }
    let check = check(&trip, &agents);
    let change = AgentNeed::ChangeExpense(dinner.id);

    // Bob may change Alice's dinner himself; his agent only his own.
    assert_eq!(
        check.execute(trip.bob.id, trip.id, change).await.unwrap(),
        AgentVerdict::Refused(AgentAccess::EditOwn)
    );
    // Alice's agent may: she recorded and paid it.
    assert_eq!(
        check.execute(trip.alice.id, trip.id, change).await.unwrap(),
        AgentVerdict::Allowed
    );
    agents
        .set_access(trip.bob.id, AgentAccess::EditAll)
        .await
        .unwrap();
    assert_eq!(
        check.execute(trip.bob.id, trip.id, change).await.unwrap(),
        AgentVerdict::Allowed
    );
    // An unknown expense is for the use case to answer.
    assert_eq!(
        check
            .execute(
                trip.bob.id,
                trip.id,
                AgentNeed::ChangeExpense(ExpenseId::from_uuid(Uuid::nil()))
            )
            .await
            .unwrap(),
        AgentVerdict::Allowed
    );
}

#[tokio::test]
async fn the_groups_limit_counts_for_everyone() {
    let trip = Trip::new(GroupPermissions {
        ai_access: AgentAccess::Read,
        ..GroupPermissions::default()
    });
    let agents = Arc::new(InMemoryAgents::default());
    agents
        .set_access(trip.alice.id, AgentAccess::EditAll)
        .await
        .unwrap();
    let check = check(&trip, &agents);
    assert_eq!(
        check.level(trip.alice.id, trip.id).await.unwrap(),
        AgentAccess::Read
    );
    assert_eq!(
        check
            .execute(trip.alice.id, trip.id, AgentNeed::Add)
            .await
            .unwrap(),
        AgentVerdict::Refused(AgentAccess::Read)
    );
    assert_eq!(
        check
            .execute(trip.alice.id, trip.id, AgentNeed::Read)
            .await
            .unwrap(),
        AgentVerdict::Allowed
    );
}

#[tokio::test]
async fn closed_groups_and_strangers_find_nothing() {
    let trip = Trip::new(GroupPermissions {
        ai_access: AgentAccess::None,
        ..GroupPermissions::default()
    });
    let agents = Arc::new(InMemoryAgents::default());
    let check = check(&trip, &agents);
    assert!(matches!(
        check.execute(trip.alice.id, trip.id, AgentNeed::Read).await,
        Err(GroupError::NotFound)
    ));
    assert!(matches!(
        check.level(trip.mallory.id, trip.id).await,
        Err(GroupError::NotFound)
    ));
}
