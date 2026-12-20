//! Unit tests for the `FinishLogin` use case with fake ports.

use std::collections::HashMap;
use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering};

use async_trait::async_trait;
use domain::{Currency, User, UserId};
use uuid::Uuid;

use super::*;
use crate::policies::AccountApproval;
use crate::ports::UpsertedUser;
use crate::ports::{
    AuthorizationParameters, AuthorizationRequest, NewUser, ProviderLogin, ProviderLogout,
    RepositoryError, UserRepository, VerifiedIdentity,
};
use crate::testing::RecordingAccountMailer;

/// Accepts the code "good" and counts the redemptions.
#[derive(Default)]
struct FakeProvider {
    redeemed: AtomicUsize,
}

#[async_trait]
impl IdentityProvider for FakeProvider {
    async fn authorization_request(
        &self,
        _extra: Option<&AuthorizationParameters>,
    ) -> Result<AuthorizationRequest, LoginError> {
        unreachable!("not used by FinishLogin")
    }

    async fn redeem(
        &self,
        code: &str,
        _pending: &PendingLogin,
    ) -> Result<ProviderLogin, LoginError> {
        self.redeemed.fetch_add(1, Ordering::SeqCst);
        if code != "good" {
            return Err(LoginError::Rejected("unknown code".to_owned()));
        }
        Ok(ProviderLogin {
            identity: VerifiedIdentity {
                issuer: "https://auth.example".to_owned(),
                subject: "alice".to_owned(),
                email: None,
                name: Some("Alice".to_owned()),
                preferred_username: None,
                locale: None,
                authenticated_at: None,
            },
            id_token: "id-token".to_owned(),
        })
    }

    async fn logout_url(&self, _id_token_hint: &str) -> Result<Option<String>, LoginError> {
        unreachable!("not used by FinishLogin")
    }

    async fn verify_logout_token(&self, _token: &str) -> Result<ProviderLogout, LoginError> {
        unreachable!("not used by FinishLogin")
    }
}

struct FakeUsers;

#[async_trait]
impl UserRepository for FakeUsers {
    async fn upsert_by_identity(
        &self,
        user: &NewUser,
    ) -> Result<Option<UpsertedUser>, RepositoryError> {
        Ok(Some(UpsertedUser {
            user: User {
                id: UserId::from_uuid(Uuid::from_u128(7)),
                display_name: user.display_name.clone(),
                email: user.email.clone(),
                locale: user.locale.clone(),
                default_currency: Currency::from_code("EUR").unwrap(),
                approved: user.approved,
            },
            created: true,
        }))
    }
}

/// Sessions in memory, keyed by token: user and ID token.
#[derive(Default)]
struct FakeSessions {
    by_token: Mutex<HashMap<String, (UserId, String)>>,
    created: AtomicUsize,
}

#[async_trait]
impl SessionRepository for FakeSessions {
    async fn create(&self, user: UserId, id_token: &str) -> Result<SessionToken, RepositoryError> {
        let token = format!("token-{}", self.created.fetch_add(1, Ordering::SeqCst));
        self.by_token
            .lock()
            .unwrap()
            .insert(token.clone(), (user, id_token.to_owned()));
        Ok(SessionToken::new(token))
    }

    async fn find_user(&self, _token: &str) -> Result<Option<User>, RepositoryError> {
        unreachable!("not used by FinishLogin")
    }

    async fn is_of_identity(
        &self,
        _token: &str,
        _issuer: &str,
        _subject: &str,
    ) -> Result<Option<bool>, RepositoryError> {
        unreachable!("not used by FinishLogin")
    }

    async fn delete(&self, token: &str) -> Result<Option<String>, RepositoryError> {
        Ok(self
            .by_token
            .lock()
            .unwrap()
            .remove(token)
            .map(|(_, id_token)| id_token))
    }

    async fn delete_for_provider_session(
        &self,
        _issuer: &str,
        _subject: Option<&str>,
        _session_id: Option<&str>,
    ) -> Result<u64, RepositoryError> {
        unreachable!("not used by FinishLogin")
    }
}

fn pending() -> PendingLogin {
    PendingLogin {
        state: "state-1".to_owned(),
        nonce: "nonce-1".to_owned(),
        code_verifier: "verifier-1".to_owned(),
    }
}

fn use_case(provider: &Arc<FakeProvider>, sessions: &Arc<FakeSessions>) -> FinishLogin {
    FinishLogin::new(
        provider.clone(),
        Arc::new(IdentifyUser::new(
            Arc::new(FakeUsers),
            AccountApproval::default(),
            Arc::new(RecordingAccountMailer::default()),
        )),
        sessions.clone(),
    )
}

#[tokio::test]
async fn starts_a_session_for_the_identified_user() {
    let provider = Arc::new(FakeProvider::default());
    let sessions = Arc::new(FakeSessions::default());
    let token = use_case(&provider, &sessions)
        .execute("good", "state-1", &pending(), None)
        .await
        .unwrap();
    let stored = sessions.by_token.lock().unwrap()[token.as_str()].clone();
    assert_eq!(
        stored,
        (UserId::from_uuid(Uuid::from_u128(7)), "id-token".to_owned())
    );
}

#[tokio::test]
async fn rejects_a_foreign_state_without_redeeming_the_code() {
    let provider = Arc::new(FakeProvider::default());
    let sessions = Arc::new(FakeSessions::default());
    let result = use_case(&provider, &sessions)
        .execute("good", "state-of-someone-else", &pending(), None)
        .await;
    assert!(matches!(result, Err(LoginError::Rejected(_))));
    assert_eq!(provider.redeemed.load(Ordering::SeqCst), 0);
    assert!(sessions.by_token.lock().unwrap().is_empty());
}

#[tokio::test]
async fn passes_on_a_rejected_code() {
    let provider = Arc::new(FakeProvider::default());
    let sessions = Arc::new(FakeSessions::default());
    let result = use_case(&provider, &sessions)
        .execute("used-up", "state-1", &pending(), None)
        .await;
    assert!(matches!(result, Err(LoginError::Rejected(_))));
    assert!(sessions.by_token.lock().unwrap().is_empty());
}

#[tokio::test]
async fn ends_the_session_the_browser_had_before() {
    let provider = Arc::new(FakeProvider::default());
    let sessions = Arc::new(FakeSessions::default());
    let finish = use_case(&provider, &sessions);
    let first = finish
        .execute("good", "state-1", &pending(), None)
        .await
        .unwrap();
    let second = finish
        .execute("good", "state-1", &pending(), Some(first.as_str()))
        .await
        .unwrap();
    let sessions = sessions.by_token.lock().unwrap();
    assert!(!sessions.contains_key(first.as_str()));
    assert!(sessions.contains_key(second.as_str()));
}
