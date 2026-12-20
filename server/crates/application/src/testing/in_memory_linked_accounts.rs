//! Linked accounts for tests: Google and GitHub are turned on, and every
//! user shares the same links, at first Google.

use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;

use crate::ports::{
    AccountLink, AuthorizationParameters, LinkedAccountDirectory, LoginProvider,
    ProviderAccountError, ProviderIdentity,
};

pub struct InMemoryLinkedAccounts {
    /// The aliases of the linked providers.
    pub linked: Mutex<Vec<String>>,
    /// Every call fails while set.
    pub unavailable: AtomicBool,
}

impl Default for InMemoryLinkedAccounts {
    fn default() -> Self {
        Self {
            linked: Mutex::new(vec!["google".to_owned()]),
            unavailable: AtomicBool::new(false),
        }
    }
}

impl InMemoryLinkedAccounts {
    fn check(&self) -> Result<(), ProviderAccountError> {
        if self.unavailable.load(Ordering::SeqCst) {
            return Err(ProviderAccountError("unavailable".into()));
        }
        Ok(())
    }
}

#[async_trait]
impl LinkedAccountDirectory for InMemoryLinkedAccounts {
    async fn login_providers(&self) -> Result<Vec<LoginProvider>, ProviderAccountError> {
        self.check()?;
        Ok([("google", "Google"), ("github", "GitHub")]
            .map(|(alias, name)| LoginProvider {
                alias: alias.to_owned(),
                name: name.to_owned(),
            })
            .into())
    }

    async fn links(
        &self,
        _identity: &ProviderIdentity,
    ) -> Result<Option<Vec<AccountLink>>, ProviderAccountError> {
        self.check()?;
        let linked = self.linked.lock().unwrap();
        Ok(Some(
            linked
                .iter()
                .map(|provider| AccountLink {
                    provider: provider.clone(),
                    account: Some(format!("me@{provider}.example")),
                })
                .collect(),
        ))
    }

    async fn unlink(
        &self,
        _identity: &ProviderIdentity,
        provider: &str,
    ) -> Result<(), ProviderAccountError> {
        self.check()?;
        self.linked.lock().unwrap().retain(|p| p != provider);
        Ok(())
    }

    fn linking(&self, provider: &str) -> AuthorizationParameters {
        AuthorizationParameters::new("kc_action", &format!("link:{provider}"))
    }
}
