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
