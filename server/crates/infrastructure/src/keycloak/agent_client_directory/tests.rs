//! Unit tests for describing AI apps' clients.

use super::describe;

#[test]
fn names_the_hosts_the_tokens_go_to() {
    let info = describe(
        "06871b85-6396-4a2e-8983-e41e45767ac9",
        Some(" Helper "),
        &[
            "https://helper.example/callback".to_owned(),
            "https://helper.example/other".to_owned(),
            "http://localhost:9999/callback".to_owned(),
        ],
    );
    assert_eq!(info.name, "Helper");
    assert_eq!(info.origin.as_deref(), Some("helper.example, localhost"));
    assert_eq!(info.return_addresses.len(), 3);
}

#[test]
fn falls_back_to_the_client_id() {
    let info = describe("https://claude.ai/oauth/client", None, &[]);
    assert_eq!(info.name, "claude.ai");
    assert_eq!(info.origin.as_deref(), Some("claude.ai"));
}
