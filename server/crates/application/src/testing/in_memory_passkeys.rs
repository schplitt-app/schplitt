//! Passkeys for tests: the same two for every user.

use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;
use chrono::DateTime;
use uuid::Uuid;

use crate::ports::{
    AuthorizationParameters, Passkey, PasskeyDirectory, ProviderAccountError, ProviderIdentity,
};

#[derive(Default)]
pub struct InMemoryPasskeys {
    /// Every call fails while set.
    pub unavailable: AtomicBool,
}

#[async_trait]
impl PasskeyDirectory for InMemoryPasskeys {
    async fn passkeys(
        &self,
        _identity: &ProviderIdentity,
    ) -> Result<Option<Vec<Passkey>>, ProviderAccountError> {
        if self.unavailable.load(Ordering::SeqCst) {
            return Err(ProviderAccountError("unavailable".into()));
        }
        let passkey = |id, name: &str, seconds| Passkey {
            id: Uuid::from_u128(id),
            name: Some(name.to_owned()),
            created_at: DateTime::from_timestamp(seconds, 0),
        };
        Ok(Some(vec![
            passkey(2, "Laptop", 2_000),
            passkey(1, "Handy", 1_000),
        ]))
    }

    fn deletion(&self, passkey: Uuid) -> AuthorizationParameters {
        AuthorizationParameters::new("kc_action", &format!("delete:{passkey}"))
    }
}
