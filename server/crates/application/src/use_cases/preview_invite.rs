//! Use case: what an invite link leads to, for anyone who holds it, even
//! without an account (ADR 0004).

use std::sync::Arc;

use chrono::{DateTime, Utc};
use domain::Name;

use crate::ports::{GroupRepository, InviteRepository};
use crate::use_cases::InviteError;
use crate::use_cases::invite_error::find_valid;

/// What the holder of a link learns before joining: no member list and no
/// amounts.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InvitePreview {
    pub group_name: Name,
    /// Including placeholders.
    pub member_count: usize,
    /// The name of the member who created the invite.
    pub invited_by: String,
    /// For a personal invite, the placeholder the user will become.
    pub placeholder_name: Option<String>,
    pub expires_at: DateTime<Utc>,
}

pub struct PreviewInvite {
    groups: Arc<dyn GroupRepository>,
    invites: Arc<dyn InviteRepository>,
}

impl PreviewInvite {
    #[must_use]
    pub fn new(groups: Arc<dyn GroupRepository>, invites: Arc<dyn InviteRepository>) -> Self {
        Self { groups, invites }
    }

    /// # Errors
    ///
    /// [`InviteError::Invalid`], [`InviteError::Storage`].
    pub async fn execute(&self, token: &str) -> Result<InvitePreview, InviteError> {
        let (invite, group) = find_valid(&self.invites, &self.groups, token).await?;
        let name_of = |member: Option<&domain::Member>| member.map(|m| m.display_name.clone());
        let invited_by = name_of(
            invite
                .created_by
                .and_then(|creator| group.member_of_user(creator)),
        )
        .ok_or(InviteError::Invalid)?;
        let placeholder_name = name_of(
            invite
                .placeholder
                .and_then(|placeholder| group.member(placeholder)),
        );
        Ok(InvitePreview {
            group_name: group.group.name,
            member_count: group.members.len(),
            invited_by,
            placeholder_name,
            expires_at: invite.expires_at,
        })
    }
}

#[cfg(test)]
mod tests;
