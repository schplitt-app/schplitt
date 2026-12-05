use super::*;
use crate::testing::user;

fn with_email(email: &str, approved: bool) -> User {
    User {
        email: Some(email.to_owned()),
        approved,
        ..user(1, "Ada")
    }
}

#[test]
fn without_approval_everyone_may_use_schplitt() {
    let policy = AccountApproval::new(false, []);

    assert!(policy.may_use(&with_email("ada@example.org", false)));
    assert!(policy.approved_from_start(None));
}

#[test]
fn waiting_accounts_may_not_use_schplitt() {
    let policy = AccountApproval::new(true, ["admin@example.org".to_owned()]);

    assert!(!policy.may_use(&with_email("ada@example.org", false)));
    assert!(policy.may_use(&with_email("ada@example.org", true)));
    assert!(!policy.approved_from_start(Some("ada@example.org")));
    assert!(!policy.approved_from_start(None));
}

#[test]
fn admins_need_no_approval_whatever_the_case() {
    let policy = AccountApproval::new(true, [" Admin@Example.org ".to_owned(), String::new()]);

    let admin = with_email("admin@EXAMPLE.org", false);
    assert!(policy.is_admin(&admin));
    assert!(policy.may_use(&admin));
    assert!(policy.approved_from_start(Some("ADMIN@example.org")));
    assert_eq!(policy.admins(), ["admin@example.org"]);
}

#[test]
fn users_without_an_address_are_no_admins() {
    let policy = AccountApproval::new(true, ["admin@example.org".to_owned()]);

    assert!(!policy.is_admin(&user(1, "Ada")));
}
