//! In memory: what Schplitt keeps about AI agents (ADR 0012), and a
//! provider that describes the clients it was told about.

use std::collections::HashMap;
use std::sync::Mutex;

use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use domain::{
    AgentAccess, AgentApp, AgentAppId, AgentAppStatus, AgentClientInfo, AgentKey, AgentKeyId,
    AgentKeyName, Currency, User, UserId,
};
use uuid::Uuid;

use crate::ports::{
    AgentClientDirectory, AgentClientRegistry, AgentClientRegistryError, AgentRepository,
    RegisteredAgentClient, RepositoryError,
};
use crate::testing::NOW;

#[derive(Default)]
pub struct InMemoryAgents {
    state: Mutex<State>,
}

#[derive(Default)]
struct State {
    access: HashMap<UserId, AgentAccess>,
    apps: Vec<(UserId, AgentApp)>,
    /// With their token and whether they were revoked.
    keys: Vec<(UserId, AgentKey, String, bool)>,
    /// Self-registered clients nobody connected, with when first noted.
    unused: HashMap<String, DateTime<Utc>>,
    next: u128,
}

impl State {
    fn id(&mut self) -> Uuid {
        self.next += 1;
        Uuid::from_u128(0xa6e0_0000 + self.next)
    }
}

fn now() -> DateTime<Utc> {
    NOW
}

/// The key's owner as the users table would have them.
fn user(id: UserId) -> User {
    User {
        id,
        display_name: "Agent user".to_owned(),
        email: None,
        locale: "en".to_owned(),
        default_currency: Currency::from_code("EUR").unwrap(),
        approved: true,
    }
}

impl InMemoryAgents {
    /// An app the user already let in.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn approved(&self, user: UserId, client_id: &str, name: &str) {
        let mut state = self.state.lock().unwrap();
        let id = AgentAppId::from_uuid(state.id());
        state.apps.push((
            user,
            AgentApp {
                id,
                client_id: client_id.to_owned(),
                name: name.to_owned(),
                origin: None,
                status: AgentAppStatus::Approved,
                created_at: now(),
                last_used_at: None,
            },
        ));
    }

    /// Makes the clients noted as unused look noted `by` earlier.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn age_unused(&self, by: TimeDelta) {
        for noted in self.state.lock().unwrap().unused.values_mut() {
            *noted -= by;
        }
    }

    /// When the app was last used, as the tests saw it.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn last_used(&self, id: AgentAppId) -> Option<DateTime<Utc>> {
        let state = self.state.lock().unwrap();
        state
            .apps
            .iter()
            .find(|(_, app)| app.id == id)
            .and_then(|(_, app)| app.last_used_at)
    }
}

#[async_trait]
impl AgentRepository for InMemoryAgents {
    async fn access(&self, user: UserId) -> Result<AgentAccess, RepositoryError> {
        let state = self.state.lock().unwrap();
        Ok(state
            .access
            .get(&user)
            .copied()
            .unwrap_or(AgentAccess::DEFAULT))
    }

    async fn set_access(&self, user: UserId, access: AgentAccess) -> Result<(), RepositoryError> {
        self.state.lock().unwrap().access.insert(user, access);
        Ok(())
    }

    async fn find_app(
        &self,
        user: UserId,
        client_id: &str,
    ) -> Result<Option<AgentApp>, RepositoryError> {
        let state = self.state.lock().unwrap();
        Ok(state
            .apps
            .iter()
            .find(|(owner, app)| *owner == user && app.client_id == client_id)
            .map(|(_, app)| app.clone()))
    }

    async fn add_app(
        &self,
        user: UserId,
        client_id: &str,
        info: &AgentClientInfo,
    ) -> Result<AgentApp, RepositoryError> {
        if let Some(app) = self.find_app(user, client_id).await? {
            return Ok(app);
        }
        let mut state = self.state.lock().unwrap();
        let app = AgentApp {
            id: AgentAppId::from_uuid(state.id()),
            client_id: client_id.to_owned(),
            name: info.name.clone(),
            origin: info.origin.clone(),
            status: AgentAppStatus::Pending,
            created_at: now(),
            last_used_at: None,
        };
        state.apps.push((user, app.clone()));
        Ok(app)
    }

    async fn apps(&self, user: UserId) -> Result<Vec<AgentApp>, RepositoryError> {
        let state = self.state.lock().unwrap();
        Ok(state
            .apps
            .iter()
            .rev()
            .filter(|(owner, _)| *owner == user)
            .map(|(_, app)| app.clone())
            .collect())
    }

    async fn set_status(
        &self,
        user: UserId,
        id: AgentAppId,
        status: AgentAppStatus,
    ) -> Result<Option<AgentApp>, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        Ok(state
            .apps
            .iter_mut()
            .find(|(owner, app)| *owner == user && app.id == id)
            .map(|(_, app)| {
                app.status = status;
                app.clone()
            }))
    }

    async fn approve_pending(
        &self,
        user: UserId,
        id: AgentAppId,
    ) -> Result<Option<AgentApp>, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        Ok(state
            .apps
            .iter_mut()
            .find(|(owner, app)| {
                *owner == user && app.id == id && app.status == AgentAppStatus::Pending
            })
            .map(|(_, app)| {
                app.status = AgentAppStatus::Approved;
                app.clone()
            }))
    }

    async fn remove_app(&self, user: UserId, id: AgentAppId) -> Result<bool, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        let before = state.apps.len();
        state
            .apps
            .retain(|(owner, app)| !(*owner == user && app.id == id));
        Ok(state.apps.len() < before)
    }

    async fn app_used(&self, id: AgentAppId) -> Result<(), RepositoryError> {
        let mut state = self.state.lock().unwrap();
        if let Some((_, app)) = state.apps.iter_mut().find(|(_, app)| app.id == id) {
            app.last_used_at = Some(now());
        }
        Ok(())
    }

    async fn create_key(
        &self,
        user: UserId,
        name: &AgentKeyName,
        lifetime: TimeDelta,
    ) -> Result<(AgentKey, String), RepositoryError> {
        let mut state = self.state.lock().unwrap();
        let id = state.id();
        let key = AgentKey {
            id: AgentKeyId::from_uuid(id),
            name: name.clone(),
            created_at: now(),
            expires_at: now() + lifetime,
            last_used_at: None,
        };
        let token = format!("{}test{}", domain::AGENT_KEY_PREFIX, state.next);
        state.keys.push((user, key.clone(), token.clone(), false));
        Ok((key, token))
    }

    async fn keys(&self, user: UserId) -> Result<Vec<AgentKey>, RepositoryError> {
        let state = self.state.lock().unwrap();
        Ok(state
            .keys
            .iter()
            .rev()
            .filter(|(owner, key, _, revoked)| *owner == user && !revoked && key.expires_at > now())
            .map(|(_, key, _, _)| key.clone())
            .collect())
    }

    async fn revoke_key(&self, user: UserId, id: AgentKeyId) -> Result<bool, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        Ok(state
            .keys
            .iter_mut()
            .find(|(owner, key, _, revoked)| *owner == user && key.id == id && !*revoked)
            .map(|entry| entry.3 = true)
            .is_some())
    }

    async fn unused_clients(
        &self,
        client_ids: &[String],
        grace: TimeDelta,
    ) -> Result<Vec<String>, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        let connected: Vec<String> = state
            .apps
            .iter()
            .map(|(_, app)| app.client_id.clone())
            .collect();
        let unused: Vec<&String> = client_ids
            .iter()
            .filter(|id| !connected.contains(id))
            .collect();
        state.unused.retain(|id, _| unused.contains(&id));
        for id in unused {
            state.unused.entry(id.clone()).or_insert_with(now);
        }
        let mut due: Vec<String> = state
            .unused
            .iter()
            .filter(|(_, noted)| **noted <= now() - grace)
            .map(|(id, _)| id.clone())
            .collect();
        due.sort();
        Ok(due)
    }

    async fn key_owner(&self, token: &str) -> Result<Option<(User, AgentKeyId)>, RepositoryError> {
        let mut state = self.state.lock().unwrap();
        Ok(state
            .keys
            .iter_mut()
            .find(|(_, key, stored, revoked)| stored == token && !revoked && key.expires_at > now())
            .map(|(owner, key, _, _)| {
                key.last_used_at = Some(now());
                (user(*owner), key.id)
            }))
    }
}

/// A provider that knows the clients it was given.
#[derive(Default)]
pub struct FixedAgentDirectory {
    clients: Mutex<HashMap<String, AgentClientInfo>>,
}

impl FixedAgentDirectory {
    /// Tells about the client from now on: it returns to `return_address`,
    /// whose host is its origin.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock, or if
    /// `return_address` has no host.
    pub fn add(&self, client_id: &str, name: &str, return_address: &str) {
        let origin = AgentClientInfo::from_client_id(return_address)
            .origin
            .expect("a return address with a host");
        self.clients.lock().unwrap().insert(
            client_id.to_owned(),
            AgentClientInfo {
                name: name.to_owned(),
                origin: Some(origin),
                return_addresses: vec![return_address.to_owned()],
            },
        );
    }
}

#[async_trait]
impl AgentClientDirectory for FixedAgentDirectory {
    async fn describe(&self, client_id: &str) -> Option<AgentClientInfo> {
        self.clients.lock().unwrap().get(client_id).cloned()
    }
}

/// A provider with the self-registered clients it was given.
#[derive(Default)]
pub struct FakeAgentClientRegistry {
    state: Mutex<RegistryState>,
}

#[derive(Default)]
struct RegistryState {
    clients: Vec<RegisteredAgentClient>,
    signed_in: Vec<String>,
    refused: Vec<String>,
    deleted: Vec<String>,
}

impl FakeAgentClientRegistry {
    /// A client an app registered, with the provider's ID `id-<client_id>`.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn register(&self, client_id: &str) {
        self.state
            .lock()
            .unwrap()
            .clients
            .push(RegisteredAgentClient {
                id: format!("id-{client_id}"),
                client_id: client_id.to_owned(),
            });
    }

    /// Someone holds a session with the client.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn sign_in(&self, client_id: &str) {
        self.state
            .lock()
            .unwrap()
            .signed_in
            .push(client_id.to_owned());
    }

    /// Deleting the client fails.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn refuse_delete(&self, client_id: &str) {
        self.state
            .lock()
            .unwrap()
            .refused
            .push(client_id.to_owned());
    }

    /// The client IDs deleted so far, in order.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn deleted(&self) -> Vec<String> {
        self.state.lock().unwrap().deleted.clone()
    }
}

#[async_trait]
impl AgentClientRegistry for FakeAgentClientRegistry {
    async fn self_registered(
        &self,
    ) -> Result<Vec<RegisteredAgentClient>, AgentClientRegistryError> {
        Ok(self.state.lock().unwrap().clients.clone())
    }

    async fn signed_in(
        &self,
        client: &RegisteredAgentClient,
    ) -> Result<bool, AgentClientRegistryError> {
        Ok(self
            .state
            .lock()
            .unwrap()
            .signed_in
            .contains(&client.client_id))
    }

    async fn delete(&self, client: &RegisteredAgentClient) -> Result<(), AgentClientRegistryError> {
        let mut state = self.state.lock().unwrap();
        if state.refused.contains(&client.client_id) {
            return Err(AgentClientRegistryError("refused".to_owned()));
        }
        state.clients.retain(|stored| stored.id != client.id);
        state.deleted.push(client.client_id.clone());
        Ok(())
    }
}
