use super::app_scopes;

#[test]
fn app_scopes_are_split_at_spaces() {
    assert_eq!(
        app_scopes("openid  profile offline_access").unwrap(),
        ["openid", "profile", "offline_access"]
    );
}

#[test]
fn app_scopes_need_openid() {
    assert!(app_scopes("profile email").is_err());
    assert!(app_scopes("").is_err());
}
