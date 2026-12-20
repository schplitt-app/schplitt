//! Unit tests for the `EndProviderSession` use case with fake ports.

use std::sync::Mutex;

use async_trait::async_trait;
use domain::{User, UserId};

use super::*;
use crate::ports::{
    AuthorizationParameters, AuthorizationRequest, PendingLogin, ProviderLogin, ProviderLogout,
    RepositoryError, SessionToken,
};

/// Accepts the token "alice-sid-1" for Alice's provider session "sid-1",
/// "alice" for all her sessions.
struct FakeProvider;

#[async_trait]
impl IdentityProvider for FakeProvider {
    async fn authorization_request(
        &self,
        _extra: Option<&AuthorizationParameters>,
    ) -> Result<AuthorizationRequest, LoginError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn redeem(
        &self,
        _code: &str,
        _pending: &PendingLogin,
    ) -> Result<ProviderLogin, LoginError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn logout_url(&self, _id_token_hint: &str) -> Result<Option<String>, LoginError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn verify_logout_token(&self, token: &str) -> Result<ProviderLogout, LoginError> {
        let session_id = match token {
            "alice-sid-1" => Some("sid-1".to_owned()),
            "alice" => None,
            _ => return Err(LoginError::Rejected("bad signature".to_owned())),
        };
        Ok(ProviderLogout {
            issuer: "https://auth.example".to_owned(),
            subject: Some("alice".to_owned()),
            session_id,
        })
    }
}

/// Records what it is asked to delete and ends two sessions each time.
#[derive(Default)]
struct FakeSessions {
    deleted: Mutex<Vec<(String, String, Option<String>)>>,
}

#[async_trait]
impl SessionRepository for FakeSessions {
    async fn create(
        &self,
        _user: UserId,
        _id_token: &str,
    ) -> Result<SessionToken, RepositoryError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn find_user(&self, _token: &str) -> Result<Option<User>, RepositoryError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn is_of_identity(
        &self,
        _token: &str,
        _issuer: &str,
        _subject: &str,
    ) -> Result<Option<bool>, RepositoryError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn delete(&self, _token: &str) -> Result<Option<String>, RepositoryError> {
        unreachable!("not used by EndProviderSession")
    }

    async fn delete_for_provider_session(
        &self,
        issuer: &str,
        subject: Option<&str>,
        session_id: Option<&str>,
    ) -> Result<u64, RepositoryError> {
        self.deleted.lock().unwrap().push((
            issuer.to_owned(),
            subject.unwrap().to_owned(),
            session_id.map(str::to_owned),
        ));
        Ok(2)
    }
}

fn use_case(sessions: &Arc<FakeSessions>) -> EndProviderSession {
    EndProviderSession::new(Arc::new(FakeProvider), sessions.clone())
}

#[tokio::test]
async fn ends_the_sessions_of_the_provider_session() {
    let sessions = Arc::new(FakeSessions::default());
    assert_eq!(use_case(&sessions).execute("alice-sid-1").await.unwrap(), 2);
    use_case(&sessions).execute("alice").await.unwrap();
    assert_eq!(
        *sessions.deleted.lock().unwrap(),
        [
            (
                "https://auth.example".to_owned(),
                "alice".to_owned(),
                Some("sid-1".to_owned())
            ),
            ("https://auth.example".to_owned(), "alice".to_owned(), None),
        ]
    );
}

#[tokio::test]
async fn ends_nothing_for_a_token_it_rejects() {
    let sessions = Arc::new(FakeSessions::default());
    let result = use_case(&sessions).execute("forged").await;
    assert!(matches!(result, Err(LoginError::Rejected(_))));
    assert!(sessions.deleted.lock().unwrap().is_empty());
}
