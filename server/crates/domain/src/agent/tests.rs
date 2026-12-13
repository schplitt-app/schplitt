//! Unit tests for AI agents' access.

use super::*;

const LEVELS: [AgentAccess; 5] = [
    AgentAccess::None,
    AgentAccess::Read,
    AgentAccess::Add,
    AgentAccess::EditOwn,
    AgentAccess::EditAll,
];

#[test]
fn the_lower_limit_counts() {
    for user in LEVELS {
        for group in LEVELS {
            assert_eq!(user.within(group), user.min(group));
            assert!(user.within(group) <= user && user.within(group) <= group);
        }
    }
    assert_eq!(
        AgentAccess::EditAll.within(AgentAccess::EditOwn),
        AgentAccess::EditOwn
    );
}

#[test]
fn each_level_adds_to_the_one_below() {
    let can = |access: AgentAccess| {
        (
            access.may_read(),
            access.may_add(),
            access.may_change(true),
            access.may_change(false),
        )
    };
    assert_eq!(can(AgentAccess::None), (false, false, false, false));
    assert_eq!(can(AgentAccess::Read), (true, false, false, false));
    assert_eq!(can(AgentAccess::Add), (true, true, false, false));
    assert_eq!(can(AgentAccess::EditOwn), (true, true, true, false));
    assert_eq!(can(AgentAccess::EditAll), (true, true, true, true));
}

#[test]
fn levels_keep_their_names() {
    for access in LEVELS {
        assert_eq!(AgentAccess::parse(access.as_str()), Ok(access));
    }
    assert!(AgentAccess::parse("all").is_err());
}

#[test]
fn tells_apps_by_their_metadata_documents_host() {
    let claude = AgentClientInfo::from_client_id("https://claude.ai/oauth/mcp-client-metadata");
    assert_eq!(claude.origin.as_deref(), Some("claude.ai"));
    assert_eq!(claude.name, "claude.ai");
    let registered = AgentClientInfo::from_client_id("06871b85-6396-4a2e-8983-e41e45767ac9");
    assert_eq!(registered.origin, None);
    assert_eq!(registered.name, "06871b85-6396-4a2e-8983-e41e45767ac9");
}

#[test]
fn key_names_are_short_and_shown() {
    assert_eq!(
        AgentKeyName::parse("  Ollama am Laptop ").unwrap().as_str(),
        "Ollama am Laptop"
    );
    for name in ["", "   ", "a\u{0007}b", &"x".repeat(101)] {
        assert!(AgentKeyName::parse(name).is_err(), "{name:?}");
    }
}

fn app(name: &str, origin: Option<&str>) -> AgentApp {
    AgentApp {
        id: AgentAppId::from_uuid(Uuid::nil()),
        client_id: "4f0c-app".to_owned(),
        name: name.to_owned(),
        origin: origin.map(str::to_owned),
        status: AgentAppStatus::Approved,
        created_at: DateTime::UNIX_EPOCH,
        last_used_at: None,
    }
}

fn acting_name(app: &AgentApp) -> String {
    match ActingAgent::app(app) {
        ActingAgent::App { name } => name,
        ActingAgent::Key => unreachable!("an app acts as an app"),
    }
}

#[test]
fn the_log_names_an_app_as_the_user_approved_it() {
    assert_eq!(
        acting_name(&app("Claude", Some("claude.ai"))),
        "Claude (claude.ai)"
    );
    assert_eq!(
        acting_name(&app("claude.ai", Some("claude.ai"))),
        "claude.ai"
    );
    assert_eq!(acting_name(&app(" Conduit ", None)), "Conduit");
    assert_eq!(acting_name(&app("", Some("chat.example"))), "chat.example");
    assert_eq!(acting_name(&app("  ", None)), "4f0c-app");
    let long = acting_name(&app(&"é".repeat(300), None));
    assert_eq!(long.chars().count(), ActingAgent::MAX_NAME_CHARS);
}

fn described(addresses: &[&str]) -> AgentClientInfo {
    AgentClientInfo {
        name: "Some app".to_owned(),
        origin: None,
        return_addresses: addresses.iter().map(|&a| a.to_owned()).collect(),
    }
}

#[test]
fn the_vendors_own_apps_are_trusted() {
    let trusted = TrustedAgentCallbacks::vendors();
    assert_eq!(
        trusted.addresses().len(),
        TrustedAgentCallbacks::VENDORS.len()
    );
    for addresses in [
        &["https://claude.ai/api/mcp/auth_callback"][..],
        &[
            "https://claude.ai/api/mcp/auth_callback",
            "https://claude.com/api/mcp/auth_callback",
        ],
        &["https://chatgpt.com/connector_platform_oauth_redirect"],
        &["https://chatgpt.com/connector/oauth/abc123"],
        &["https://callback.mistral.ai/v1/integrations_auth/oauth2_callback"],
    ] {
        assert!(trusted.trusts(&described(addresses)), "{addresses:?}");
    }
}

#[test]
fn every_return_address_must_be_a_vendors_own() {
    let trusted = TrustedAgentCallbacks::vendors();
    for addresses in [
        // A third party's GPT action, or anyone's host.
        &["https://chatgpt.com/aip/g-123/oauth/callback"][..],
        &["https://attacker.example/cb"],
        &["https://claude.ai/api/mcp/auth_callback", "evil-app://cb"],
        &["https://chatgpt.com/connector/oauth/../../aip/g-1/oauth/callback"],
        &["https://claude.ai/api/mcp/auth_callback/more"],
        &["https://claude.ai/api/mcp/auth_callback?x=1"],
        &["https://claude.ai/api/mcp/auth_callback*"],
        &["https://chatgpt.com/connector/oauth/*"],
        &["http://claude.ai/api/mcp/auth_callback"],
        &["https://me@claude.ai/api/mcp/auth_callback"],
        &["https://evil.claude.ai/api/mcp/auth_callback"],
        // A provider that does not tell them lets the app wait.
        &[],
    ] {
        assert!(!trusted.trusts(&described(addresses)), "{addresses:?}");
    }
    assert!(
        !TrustedAgentCallbacks::default()
            .trusts(&described(&["https://claude.ai/api/mcp/auth_callback"]))
    );
}

#[test]
fn trusted_callbacks_are_plain_https_addresses() {
    let trusted =
        TrustedAgentCallbacks::parse([" https://chat.example/cb ", "https://a.example/x/"])
            .unwrap();
    assert_eq!(
        trusted.addresses(),
        ["https://chat.example/cb", "https://a.example/x/"]
    );
    for wrong in [
        "claude.ai",
        "http://a.example/cb",
        "https://a.example/cb?x=1",
        "",
        "https://a.example/*",
    ] {
        assert_eq!(
            TrustedAgentCallbacks::parse([wrong]),
            Err(InvalidAgentCallback(wrong.to_owned())),
            "{wrong}"
        );
    }
}
