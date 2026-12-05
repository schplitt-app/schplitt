//! Unit tests for declining an account.

use chrono::TimeZone;

use super::*;
use crate::testing::{
    AccountMail, InMemoryPendingAccounts, RecordingAccountMailer, RecordingProviderAccounts, Trip,
    user,
};

fn admin() -> User {
    User {
        email: Some("admin@example.org".to_owned()),
        ..user(1, "Admin")
    }
}

struct Setup {
    use_case: RejectAccount,
    accounts: Arc<InMemoryPendingAccounts>,
    provider: Arc<RecordingProviderAccounts>,
    mailer: Arc<RecordingAccountMailer>,
}

fn setup(trip: &Trip) -> Setup {
    let accounts = Arc::new(InMemoryPendingAccounts::default());
    let provider = Arc::new(RecordingProviderAccounts::default());
    let mailer = Arc::new(RecordingAccountMailer::default());
    let delete_account = Arc::new(DeleteAccount::new(
        trip.groups.clone(),
        trip.groups.clone(),
        Some(provider.clone()),
    ));
    let approval = AccountApproval::new(true, ["admin@example.org".to_owned()]);
    Setup {
        use_case: RejectAccount::new(accounts.clone(), delete_account, approval, mailer.clone()),
        accounts,
        provider,
        mailer,
    }
}

#[tokio::test]
async fn declining_deletes_the_account_and_tells_the_user() {
    let trip = Trip::trusting();
    let setup = setup(&trip);
    let ada = user(42, "Ada");
    setup
        .accounts
        .wait(&ada, chrono::Utc.timestamp_opt(0, 0).unwrap());

    setup.use_case.execute(&admin(), ada.id).await.unwrap();

    assert_eq!(setup.provider.deleted().len(), 1);
    assert_eq!(
        setup.provider.deleted()[0].subject,
        ada.id.as_uuid().to_string()
    );
    assert_eq!(setup.mailer.sent(), [AccountMail::Rejected(ada.id)]);
}

#[tokio::test]
async fn only_waiting_accounts_are_declined() {
    let trip = Trip::trusting();
    let setup = setup(&trip);

    let result = setup.use_case.execute(&admin(), trip.bob.id).await;

    assert!(matches!(result, Err(AccountReviewError::NotWaiting)));
    assert_eq!(setup.provider.deleted(), []);
    assert_eq!(setup.mailer.sent(), []);
}

#[tokio::test]
async fn only_admins_decline() {
    let trip = Trip::trusting();
    let setup = setup(&trip);
    let ada = user(42, "Ada");
    setup
        .accounts
        .wait(&ada, chrono::Utc.timestamp_opt(0, 0).unwrap());

    let result = setup.use_case.execute(&trip.alice, ada.id).await;

    assert!(matches!(result, Err(AccountReviewError::Forbidden)));
    assert_eq!(setup.provider.deleted(), []);
}
