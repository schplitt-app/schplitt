//! Unit tests for random tokens.

use super::*;

#[test]
fn tokens_are_url_safe_and_differ() {
    let first = random_token();
    assert_eq!(first.len(), 43);
    assert!(
        first
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
    );
    assert_ne!(first, random_token());
}
