//! `PgAgentRepository` against `PostgreSQL`.

use super::*;
use crate::postgres::MIGRATOR;
use crate::postgres::testing::user;

fn info(name: &str, origin: &str) -> AgentClientInfo {
    AgentClientInfo {
        name: name.to_owned(),
        origin: Some(origin.to_owned()),
        return_addresses: Vec::new(),
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn each_user_has_an_own_limit(pool: PgPool) {
    let alice = user(&pool, "alice", "Alice").await;
    let agents = PgAgentRepository::new(pool);
    assert_eq!(agents.access(alice.id).await.unwrap(), AgentAccess::DEFAULT);
    agents
        .set_access(alice.id, AgentAccess::Read)
        .await
        .unwrap();
    assert_eq!(agents.access(alice.id).await.unwrap(), AgentAccess::Read);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn apps_wait_until_their_user_decides(pool: PgPool) {
    let alice = user(&pool, "alice", "Alice").await;
    let bob = user(&pool, "bob", "Bob").await;
    let agents = PgAgentRepository::new(pool);

    let app = agents
        .add_app(alice.id, "client-1", &info("Helper", "helper.example"))
        .await
        .unwrap();
    assert_eq!(app.status, AgentAppStatus::Pending);
    assert_eq!(app.origin.as_deref(), Some("helper.example"));
    // Added twice, kept once; what the app says the second time changes
    // nothing.
    let again = agents
        .add_app(alice.id, "client-1", &info("Other", "evil.example"))
        .await
        .unwrap();
    assert_eq!(again, app);
    // Bob's app with the same client is his own.
    agents
        .add_app(bob.id, "client-1", &info("Helper", "helper.example"))
        .await
        .unwrap();

    assert!(
        agents
            .set_status(bob.id, app.id, AgentAppStatus::Approved)
            .await
            .unwrap()
            .is_none()
    );
    let approved = agents
        .set_status(alice.id, app.id, AgentAppStatus::Approved)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(approved.status, AgentAppStatus::Approved);
    agents.app_used(app.id).await.unwrap();
    let found = agents
        .find_app(alice.id, "client-1")
        .await
        .unwrap()
        .unwrap();
    assert!(found.last_used_at.is_some());
    assert_eq!(agents.apps(alice.id).await.unwrap().len(), 1);

    assert!(!agents.remove_app(bob.id, app.id).await.unwrap());
    assert!(agents.remove_app(alice.id, app.id).await.unwrap());
    assert!(
        agents
            .find_app(alice.id, "client-1")
            .await
            .unwrap()
            .is_none()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn only_a_waiting_app_is_approved_without_the_user(pool: PgPool) {
    let alice = user(&pool, "alice", "Alice").await;
    let bob = user(&pool, "bob", "Bob").await;
    let agents = PgAgentRepository::new(pool);
    let helper = info("Helper", "helper.example");
    let waiting = agents.add_app(alice.id, "1", &helper).await.unwrap();
    let refused = agents.add_app(alice.id, "2", &helper).await.unwrap();
    agents
        .set_status(alice.id, refused.id, AgentAppStatus::Rejected)
        .await
        .unwrap();

    let approve = async |user: UserId, id| agents.approve_pending(user, id).await.unwrap();
    assert_eq!(approve(bob.id, waiting.id).await, None);
    assert_eq!(approve(alice.id, refused.id).await, None);
    assert_eq!(
        approve(alice.id, waiting.id).await.unwrap().status,
        AgentAppStatus::Approved
    );
    let refused = agents.find_app(alice.id, "2").await.unwrap().unwrap();
    assert_eq!(refused.status, AgentAppStatus::Rejected);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keys_work_until_revoked_or_expired(pool: PgPool) {
    let alice = user(&pool, "alice", "Alice").await;
    let agents = PgAgentRepository::new(pool.clone());
    let name = AgentKeyName::parse("Ollama").unwrap();

    let (key, token) = agents
        .create_key(alice.id, &name, TimeDelta::days(30))
        .await
        .unwrap();
    assert!(token.starts_with(AGENT_KEY_PREFIX));
    assert_eq!((key.expires_at - key.created_at).num_days(), 30);
    let (owner, id) = agents.key_owner(&token).await.unwrap().unwrap();
    assert_eq!((owner.id, id), (alice.id, key.id));
    assert_eq!(
        agents.key_owner("schplitt_agent_guess").await.unwrap(),
        None
    );
    assert_eq!(agents.key_owner("not-a-key").await.unwrap(), None);
    // Only the hash is kept.
    let stored: i64 = sqlx::query_scalar(
        "SELECT count(*) FROM agent_keys WHERE token_hash = convert_to($1, 'UTF8')",
    )
    .bind(&token)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(stored, 0);

    assert!(agents.revoke_key(alice.id, key.id).await.unwrap());
    assert!(!agents.revoke_key(alice.id, key.id).await.unwrap());
    assert_eq!(agents.key_owner(&token).await.unwrap(), None);
    assert_eq!(agents.keys(alice.id).await.unwrap(), Vec::new());

    let (old, old_token) = agents
        .create_key(alice.id, &name, TimeDelta::days(1))
        .await
        .unwrap();
    sqlx::query(
        "UPDATE agent_keys SET created_at = now() - interval '3 days',
         expires_at = now() - interval '1 day' WHERE id = $1",
    )
    .bind(old.id.as_uuid())
    .execute(&pool)
    .await
    .unwrap();
    assert_eq!(agents.key_owner(&old_token).await.unwrap(), None);
    assert_eq!(agents.keys(alice.id).await.unwrap(), Vec::new());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn notes_clients_nobody_connected_until_they_are_due(pool: PgPool) {
    let alice = user(&pool, "alice", "Alice").await;
    let agents = PgAgentRepository::new(pool.clone());
    agents
        .add_app(alice.id, "connected", &info("Helper", "helper.example"))
        .await
        .unwrap();
    let ids = ["spam".to_owned(), "connected".to_owned(), "gone".to_owned()];
    let week = TimeDelta::days(7);
    assert_eq!(
        agents.unused_clients(&ids, week).await.unwrap(),
        Vec::<String>::new()
    );
    assert_eq!(
        agents
            .unused_clients(&ids, TimeDelta::zero())
            .await
            .unwrap(),
        ["gone", "spam"]
    );

    // A week later "gone" is gone and "spam" is due; noting again keeps
    // when it was first noted.
    sqlx::query("UPDATE unused_agent_clients SET created_at = now() - interval '8 days'")
        .execute(&pool)
        .await
        .unwrap();
    assert_eq!(
        agents.unused_clients(&ids[..2], week).await.unwrap(),
        ["spam"]
    );
    let noted: Vec<String> =
        sqlx::query_scalar("SELECT client_id FROM unused_agent_clients ORDER BY client_id")
            .fetch_all(&pool)
            .await
            .unwrap();
    assert_eq!(noted, ["spam"]);

    // Connected by a user, it is forgotten.
    agents
        .add_app(alice.id, "spam", &info("Spam", "spam.example"))
        .await
        .unwrap();
    assert_eq!(
        agents.unused_clients(&ids, week).await.unwrap(),
        Vec::<String>::new()
    );
}
