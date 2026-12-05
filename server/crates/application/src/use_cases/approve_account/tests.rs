//! Unit tests for approving an account.

use chrono::TimeZone;

use super::*;
use crate::testing::{AccountMail, InMemoryPendingAccounts, RecordingAccountMailer, user};

fn admin() -> User {
    User {
        email: Some("admin@example.org".to_owned()),
        ..user(1, "Admin")
    }
}

fn setup() -> (
    ApproveAccount,
    Arc<InMemoryPendingAccounts>,
    Arc<RecordingAccountMailer>,
) {
    let accounts = Arc::new(InMemoryPendingAccounts::default());
    let mailer = Arc::new(RecordingAccountMailer::default());
    let approval = AccountApproval::new(true, ["admin@example.org".to_owned()]);
    let use_case = ApproveAccount::new(accounts.clone(), approval, mailer.clone());
    (use_case, accounts, mailer)
}

#[tokio::test]
async fn admins_approve_waiting_accounts_and_the_user_hears_of_it() {
    let (use_case, accounts, mailer) = setup();
    let ada = user(2, "Ada");
    accounts.wait(&ada, chrono::Utc.timestamp_opt(0, 0).unwrap());

    let approved = use_case.execute(&admin(), ada.id).await.unwrap();

    assert!(approved.approved);
    assert_eq!(mailer.sent(), [AccountMail::Approved(ada.id)]);
    assert!(matches!(
        use_case.execute(&admin(), ada.id).await,
        Err(AccountReviewError::NotWaiting)
    ));
}

#[tokio::test]
async fn only_admins_approve() {
    let (use_case, accounts, mailer) = setup();
    let ada = user(2, "Ada");
    accounts.wait(&ada, chrono::Utc.timestamp_opt(0, 0).unwrap());

    let result = use_case.execute(&user(3, "Bob"), ada.id).await;

    assert!(matches!(result, Err(AccountReviewError::Forbidden)));
    assert_eq!(mailer.sent(), []);
}
