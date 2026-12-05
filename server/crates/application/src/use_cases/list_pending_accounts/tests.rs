//! Unit tests for listing the accounts waiting for approval.

use chrono::TimeZone;
use domain::User;

use super::*;
use crate::testing::{InMemoryPendingAccounts, user};

fn admin(n: u128) -> User {
    User {
        email: Some(format!("admin{n}@example.org")),
        ..user(n, "Admin")
    }
}

#[tokio::test]
async fn admins_see_the_waiting_accounts_but_no_admins() {
    let accounts = Arc::new(InMemoryPendingAccounts::default());
    let approval = AccountApproval::new(
        true,
        [
            "admin1@example.org".to_owned(),
            "admin2@example.org".to_owned(),
        ],
    );
    let ada = user(3, "Ada");
    let at = chrono::Utc.timestamp_opt(0, 0).unwrap();
    accounts.wait(&ada, at);
    // Became an admin after signing up.
    accounts.wait(&admin(2), at);

    let listed = ListPendingAccounts::new(accounts, approval.clone())
        .execute(&admin(1))
        .await
        .unwrap();

    assert_eq!(
        listed
            .iter()
            .map(|account| account.user.id)
            .collect::<Vec<_>>(),
        [ada.id]
    );
}

#[tokio::test]
async fn only_admins_see_them() {
    let accounts = Arc::new(InMemoryPendingAccounts::default());
    let approval = AccountApproval::new(true, ["admin1@example.org".to_owned()]);

    let result = ListPendingAccounts::new(accounts, approval)
        .execute(&user(3, "Ada"))
        .await;

    assert!(matches!(result, Err(AccountReviewError::Forbidden)));
}
