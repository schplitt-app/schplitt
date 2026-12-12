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

use crate::ports::{AgentClientDirectory, AgentRepository, RepositoryError};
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
    /// Tells about the client from now on.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn add(&self, client_id: &str, name: &str, origin: &str) {
        self.clients.lock().unwrap().insert(
            client_id.to_owned(),
            AgentClientInfo {
                name: name.to_owned(),
                origin: Some(origin.to_owned()),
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
