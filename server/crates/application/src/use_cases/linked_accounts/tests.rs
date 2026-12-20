//! Which linked accounts may go, and when. The requests are tested in
//! `crates/api/tests/linked_account.rs`.

use super::*;
use crate::testing::{InMemoryCredentials, InMemoryLinkedAccounts};

fn identity() -> ProviderIdentity {
    ProviderIdentity {
        issuer: "https://auth.example".to_owned(),
        subject: "alice".to_owned(),
    }
}

#[test]
fn only_a_recent_sign_in_is_fresh() {
    let now = SystemTime::now();
    let ago = |seconds| Some(now - Duration::from_secs(seconds));
    assert!(is_fresh(ago(0), now));
    assert!(is_fresh(ago(300), now));
    assert!(!is_fresh(ago(331), now));
    assert!(!is_fresh(None, now));
    // A clock that runs ahead a little, but no time made up.
    assert!(is_fresh(Some(now + Duration::from_secs(20)), now));
    assert!(!is_fresh(Some(now + Duration::from_secs(3600)), now));
}

#[tokio::test]
async fn one_way_to_sign_in_has_to_stay() {
    let links = Arc::new(InMemoryLinkedAccounts::default());
    let credentials = Arc::new(InMemoryCredentials::default());
    let directories = Directories {
        links: links.clone(),
        credentials: credentials.clone(),
    };
    let can_unlink = async || {
        let accounts = directories.accounts(&identity()).await.unwrap();
        accounts
            .into_iter()
            .filter(|account| account.can_unlink)
            .map(|account| account.provider)
            .collect::<Vec<_>>()
    };
    let link = |providers: &[&str]| {
        *links.linked.lock().unwrap() = providers.iter().map(|&p| p.to_owned()).collect();
    };

    assert_eq!(can_unlink().await, ["google"]);

    credentials
        .none
        .store(true, std::sync::atomic::Ordering::SeqCst);
    assert_eq!(can_unlink().await, Vec::<String>::new());
    link(&["google", "github"]);
    assert_eq!(can_unlink().await, ["google", "github"]);
    // A provider that is turned off lets nobody in.
    link(&["google", "turned-off"]);
    assert_eq!(can_unlink().await, Vec::<String>::new());
}
