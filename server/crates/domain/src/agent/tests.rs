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
        name: "Claude".to_owned(),
        origin: Some("claude.ai".to_owned()),
        return_addresses: addresses.iter().map(|&a| a.to_owned()).collect(),
    }
}

#[test]
fn only_metadata_documents_on_trusted_hosts_are_trusted() {
    let trusted = TrustedAgentHosts::vendors();
    let claude = described(&["https://claude.ai/api/mcp/auth_callback"]);
    assert!(trusted.trusts("https://claude.ai/oauth/mcp-oauth-client-metadata", &claude));
    assert!(trusted.trusts(
        "https://CHAT.MISTRAL.AI/client.json",
        &described(&["https://claude.com/cb"])
    ));
    // Not on the host itself, not over HTTPS, or not an address at all.
    for client_id in [
        "https://evil.claude.ai/client.json",
        "https://claude.ai.example/client.json",
        "http://claude.ai/client.json",
        "https://me@claude.ai/client.json",
        "06871b85-6396-4a2e-8983-e41e45767ac9",
    ] {
        assert!(!trusted.trusts(client_id, &claude), "{client_id}");
    }
    assert!(!TrustedAgentHosts::default().trusts("https://claude.ai/client.json", &claude));
}

#[test]
fn every_return_address_must_be_on_a_trusted_host() {
    let trusted = TrustedAgentHosts::vendors();
    let id = "https://claude.ai/chosen-by-anyone";
    assert!(trusted.may_trust(id));
    // Some providers let anyone register a client under such an ID.
    assert!(!trusted.trusts(id, &described(&["https://attacker.example/cb"])));
    assert!(!trusted.trusts(id, &described(&["https://claude.ai/cb", "evil-app://cb"])));
    assert!(!trusted.trusts(id, &described(&["https://claude.ai@attacker.example/cb"])));
    assert!(!trusted.trusts(id, &described(&["*"])));
    // A provider that does not tell them lets the app wait.
    assert!(!trusted.trusts(id, &described(&[])));
    assert!(!trusted.trusts(id, &AgentClientInfo::from_client_id(id)));
}

#[test]
fn trusted_hosts_are_bare_host_names() {
    assert_eq!(
        TrustedAgentHosts::parse([" Chat.Example ", "claude.ai"])
            .unwrap()
            .hosts(),
        ["chat.example", "claude.ai"]
    );
    for wrong in [
        "https://claude.ai",
        "claude.ai/",
        "claude.ai:443",
        "",
        "a b",
        "1.2.3.4",
    ] {
        assert_eq!(
            TrustedAgentHosts::parse([wrong]),
            Err(InvalidAgentHost(wrong.trim().to_owned())),
            "{wrong}"
        );
    }
}
