//! AI agents that act for a user (ADR 0012): how far they may go, the AI
//! apps a user let in, and the keys of clients without OAuth.

use std::fmt;

use chrono::{DateTime, Utc};
use uuid::Uuid;

/// Agent keys start with this, so the MCP endpoint tells them from the
/// provider's tokens and secret scanners can find them.
pub const AGENT_KEY_PREFIX: &str = "schplitt_agent_";

/// How far an AI agent may go, from nothing to changing others' entries.
/// The user sets one for all their agents, the group's owners one for the
/// group; the lower counts, and never more than the user may themselves.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum AgentAccess {
    /// Sees nothing.
    None,
    /// Reads groups, entries and balances.
    Read,
    /// Also records expenses and payments.
    Add,
    /// Also changes the entries the user recorded or paid, sent or
    /// received.
    EditOwn,
    /// Also changes those of others, where the group lets the user.
    EditAll,
}

/// Not one of the levels' names.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("unknown agent access {0:?}")]
pub struct UnknownAgentAccess(pub String);

impl AgentAccess {
    /// Where users and groups start: agents read and record, but change
    /// nothing until someone allows more.
    pub const DEFAULT: Self = Self::Add;

    /// What the user's agents may do in a group: the lower of both limits.
    #[must_use]
    pub fn within(self, group: Self) -> Self {
        self.min(group)
    }

    #[must_use]
    pub fn may_read(self) -> bool {
        self >= Self::Read
    }

    #[must_use]
    pub fn may_add(self) -> bool {
        self >= Self::Add
    }

    /// Whether an agent may change an entry the user may change; `own` if
    /// it is one of the user's own.
    #[must_use]
    pub fn may_change(self, own: bool) -> bool {
        self == Self::EditAll || (own && self == Self::EditOwn)
    }

    /// The name stored and sent, such as `edit_own`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::None => "none",
            Self::Read => "read",
            Self::Add => "add",
            Self::EditOwn => "edit_own",
            Self::EditAll => "edit_all",
        }
    }

    /// # Errors
    ///
    /// [`UnknownAgentAccess`] for anything but the names [`Self::as_str`]
    /// gives.
    pub fn parse(name: &str) -> Result<Self, UnknownAgentAccess> {
        Ok(match name {
            "none" => Self::None,
            "read" => Self::Read,
            "add" => Self::Add,
            "edit_own" => Self::EditOwn,
            "edit_all" => Self::EditAll,
            other => return Err(UnknownAgentAccess(other.to_owned())),
        })
    }
}

impl fmt::Display for AgentAccess {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AgentAppId(Uuid);

impl AgentAppId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

/// Whether the user let an AI app in.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AgentAppStatus {
    /// Signed in, waiting for the user's decision; it reaches nothing.
    Pending,
    Approved,
    /// The user refused it; it stays refused until they remove it.
    Rejected,
}

impl AgentAppStatus {
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Pending => "pending",
            Self::Approved => "approved",
            Self::Rejected => "rejected",
        }
    }

    /// # Errors
    ///
    /// The unknown name.
    pub fn parse(name: &str) -> Result<Self, String> {
        Ok(match name {
            "pending" => Self::Pending,
            "approved" => Self::Approved,
            "rejected" => Self::Rejected,
            other => return Err(other.to_owned()),
        })
    }
}

/// What a change came through when an agent made it for the user, as the
/// activity log keeps it (ADR 0012).
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ActingAgent {
    /// An AI app, by the name users decided about: what it calls itself,
    /// and where the provider sends its tokens if that differs.
    App { name: String },
    /// One of the user's agent keys.
    Key,
}

impl ActingAgent {
    /// The most of an app's name the log keeps, in characters.
    pub const MAX_NAME_CHARS: usize = 200;

    /// The app as the user saw it when approving it, such as
    /// `Claude (claude.ai)`, cut to [`Self::MAX_NAME_CHARS`]; its client
    /// ID if it has neither name nor origin.
    #[must_use]
    pub fn app(app: &AgentApp) -> Self {
        let name = app.name.trim();
        let name = match (&app.origin, name.is_empty()) {
            (Some(origin), true) => origin.clone(),
            (Some(origin), false) if origin != name => format!("{name} ({origin})"),
            (_, false) => name.to_owned(),
            (None, true) => app.client_id.clone(),
        };
        Self::App {
            name: name.chars().take(Self::MAX_NAME_CHARS).collect(),
        }
    }
}

/// An AI app that signed in for a user.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AgentApp {
    pub id: AgentAppId,
    /// The provider's client ID: a URL for apps with a client ID metadata
    /// document, a random ID for apps that registered themselves.
    pub client_id: String,
    /// What the app calls itself; anyone can choose it.
    pub name: String,
    /// Where the provider sends the app's tokens, such as `claude.ai`:
    /// the part users can trust. `None` if the provider does not say.
    pub origin: Option<String>,
    pub status: AgentAppStatus,
    pub created_at: DateTime<Utc>,
    pub last_used_at: Option<DateTime<Utc>>,
}

/// What the provider tells about an AI app's client.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AgentClientInfo {
    pub name: String,
    pub origin: Option<String>,
    /// The return addresses the provider has for the client, where it
    /// sends the user with a code; empty if it does not tell.
    pub return_addresses: Vec<String>,
}

impl AgentClientInfo {
    /// What can be told from the client ID alone: a client ID metadata
    /// document's host, or the ID itself.
    #[must_use]
    pub fn from_client_id(client_id: &str) -> Self {
        let host = url::Url::parse(client_id)
            .ok()
            .filter(|url| url.scheme() == "https" || url.scheme() == "http")
            .and_then(|url| url.host_str().map(str::to_owned));
        Self {
            name: host.clone().unwrap_or_else(|| shorten(client_id, 200)),
            origin: host,
            return_addresses: Vec::new(),
        }
    }
}

/// The hosts whose AI apps count as approved as soon as they sign in
/// (ADR 0012): apps whose client ID is the HTTPS address of a client ID
/// metadata document on one of them, and whose return addresses the
/// provider knows and are all there too. The provider fetches such a
/// document from its address, so only that vendor can name the client.
/// The return addresses are checked as well because some providers let
/// anyone register a client with an ID of their choosing. Other apps wait
/// for the user.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct TrustedAgentHosts(Vec<String>);

/// Not a bare host such as `claude.ai`.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("{0:?} is not a host name such as claude.ai")]
pub struct InvalidAgentHost(pub String);

impl TrustedAgentHosts {
    /// Claude's, Gemini's and Le Chat's, as the Keycloak example lets them
    /// register.
    pub const VENDORS: [&str; 4] = [
        "claude.ai",
        "claude.com",
        "gemini.google.com",
        "chat.mistral.ai",
    ];

    /// # Errors
    ///
    /// [`InvalidAgentHost`] for anything but a host name: no scheme, path,
    /// port or empty entry.
    pub fn parse<I, S>(hosts: I) -> Result<Self, InvalidAgentHost>
    where
        I: IntoIterator<Item = S>,
        S: AsRef<str>,
    {
        hosts
            .into_iter()
            .map(|host| {
                let input = host.as_ref().trim();
                let host = input.to_ascii_lowercase();
                let bare = !host.is_empty()
                    && host
                        .chars()
                        .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '.')
                    && matches!(url::Host::parse(&host), Ok(url::Host::Domain(_)));
                if bare {
                    Ok(host)
                } else {
                    Err(InvalidAgentHost(input.to_owned()))
                }
            })
            .collect::<Result<_, _>>()
            .map(Self)
    }

    #[must_use]
    pub fn vendors() -> Self {
        Self(Self::VENDORS.iter().map(|&host| host.to_owned()).collect())
    }

    #[must_use]
    pub fn hosts(&self) -> &[String] {
        &self.0
    }

    /// Whether `address` is an HTTPS address on one of the hosts itself,
    /// not on a host below it.
    fn holds(&self, address: &str) -> bool {
        let Ok(url) = url::Url::parse(address) else {
            return false;
        };
        url.scheme() == "https"
            && url.username().is_empty()
            && url.password().is_none()
            && url
                .host_str()
                .is_some_and(|host| self.0.iter().any(|trusted| trusted == host))
    }

    /// Whether the client ID may be a metadata document on one of the
    /// hosts, before asking the provider about the client.
    #[must_use]
    pub fn may_trust(&self, client_id: &str) -> bool {
        self.holds(client_id)
    }

    /// Whether the app with this client ID, as the provider describes it,
    /// is one of the hosts' own.
    #[must_use]
    pub fn trusts(&self, client_id: &str, info: &AgentClientInfo) -> bool {
        self.holds(client_id)
            && !info.return_addresses.is_empty()
            && info
                .return_addresses
                .iter()
                .all(|address| self.holds(address))
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AgentKeyId(Uuid);

impl AgentKeyId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

/// A key a user made for a client without OAuth; the token itself is
/// shown once and only its hash is kept.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AgentKey {
    pub id: AgentKeyId,
    pub name: AgentKeyName,
    pub created_at: DateTime<Utc>,
    pub expires_at: DateTime<Utc>,
    pub last_used_at: Option<DateTime<Utc>>,
}

/// 1 to 100 characters, without characters that are not shown.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AgentKeyName(String);

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("a key's name has 1 to 100 characters, without control characters")]
pub struct InvalidAgentKeyName;

impl AgentKeyName {
    pub const MAX_CHARS: usize = 100;

    /// # Errors
    ///
    /// [`InvalidAgentKeyName`] if it is empty after trimming, too long or
    /// has control characters.
    pub fn parse(input: &str) -> Result<Self, InvalidAgentKeyName> {
        let name = input.trim();
        let count = name.chars().count();
        if count == 0 || count > Self::MAX_CHARS || name.chars().any(char::is_control) {
            return Err(InvalidAgentKeyName);
        }
        Ok(Self(name.to_owned()))
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

fn shorten(text: &str, chars: usize) -> String {
    text.chars().take(chars).collect()
}

#[cfg(test)]
mod tests;
