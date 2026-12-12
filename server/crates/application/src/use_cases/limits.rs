//! Limits the operator sets for the server (`MAX_GROUPS_PER_USER`,
//! `MAX_GROUP_MEMBERS`, `MAX_AI_CLIENTS_PER_USER`), so that a public
//! server can bound what one user takes up.

/// How many groups a user may be in and how many members with an account
/// a group may have. Checked before the write, like the permissions: two
/// joins at the same moment can pass a limit by one.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Limits {
    /// Most groups a user may be a current member of, whether created or
    /// joined; `None` sets no limit.
    pub groups_per_user: Option<usize>,
    /// Most current members with an account in a group. Placeholders do
    /// not count; only [`domain::Group::MAX_MEMBERS`] bounds them.
    pub members_with_account: usize,
    /// Most AI clients a user may have at once: approved AI apps and
    /// agent keys that still work, together (ADR 0012).
    pub ai_clients_per_user: usize,
}

impl Limits {
    /// The default number of members with an account per group.
    pub const DEFAULT_MEMBERS_WITH_ACCOUNT: usize = 100;
    /// The highest `members_with_account` that makes sense: a group cannot
    /// have more members in all.
    pub const MOST_MEMBERS: usize = domain::Group::MAX_MEMBERS;
    /// The default number of AI clients per user.
    pub const DEFAULT_AI_CLIENTS_PER_USER: usize = 3;

    /// Whether a user in `groups` groups may create or join one more.
    #[must_use]
    pub fn allows_another_group(&self, groups: usize) -> bool {
        self.groups_per_user.is_none_or(|limit| groups < limit)
    }
}

impl Default for Limits {
    /// No limit on groups per user, 100 members with an account per group,
    /// 3 AI clients per user.
    fn default() -> Self {
        Self {
            groups_per_user: None,
            members_with_account: Self::DEFAULT_MEMBERS_WITH_ACCOUNT,
            ai_clients_per_user: Self::DEFAULT_AI_CLIENTS_PER_USER,
        }
    }
}
