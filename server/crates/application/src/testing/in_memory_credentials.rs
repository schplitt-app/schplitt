//! Credentials for tests: the same for every user.

use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;
use chrono::DateTime;
use uuid::Uuid;

use crate::ports::{
    AuthorizationParameters, Credential, CredentialDirectory, Credentials, ProviderAccountError,
    ProviderIdentity,
};

#[derive(Default)]
pub struct InMemoryCredentials {
    /// Every call fails while set.
    pub unavailable: AtomicBool,
    /// Only other providers let the user in while set.
    pub none: AtomicBool,
}

#[async_trait]
impl CredentialDirectory for InMemoryCredentials {
    async fn credentials(
        &self,
        _identity: &ProviderIdentity,
    ) -> Result<Option<Credentials>, ProviderAccountError> {
        if self.unavailable.load(Ordering::SeqCst) {
            return Err(ProviderAccountError("unavailable".into()));
        }
        if self.none.load(Ordering::SeqCst) {
            return Ok(Some(Credentials::default()));
        }
        let credential = |id, name: &str, seconds| Credential {
            id: Uuid::from_u128(id),
            name: Some(name.to_owned()),
            created_at: DateTime::from_timestamp(seconds, 0),
        };
        Ok(Some(Credentials {
            has_password: true,
            passkeys: vec![
                credential(2, "Laptop", 2_000),
                credential(1, "Handy", 1_000),
            ],
            totp_apps: vec![credential(3, "Aegis", 3_000)],
        }))
    }

    fn deletion(&self, credential: Uuid) -> AuthorizationParameters {
        AuthorizationParameters::new("kc_action", &format!("delete:{credential}"))
    }
}
