//! Whether a live invite still lets people join (ADR 0004). An invite acts
//! for the member who created it, who must still be allowed to create it.
//! When they lose that right, their invites are also revoked for good; this
//! check covers the time in between. A personal invite also needs its
//! placeholder.

use domain::{Invite, Member};

use crate::policies::GroupAccess;
use crate::ports::GroupWithMembers;

/// `invite` must belong to `group` and be live: not expired, used up or
/// revoked.
#[must_use]
pub fn invite_is_valid(invite: &Invite, group: &GroupWithMembers) -> bool {
    let creator_may_invite = invite
        .created_by
        .and_then(|creator| GroupAccess::of(creator, group))
        .is_some_and(|access| {
            if invite.placeholder.is_some() {
                access.can_invite_for_placeholders()
            } else {
                access.can_invite()
            }
        });
    let placeholder_is_free = invite.placeholder.is_none_or(|placeholder| {
        group
            .member(placeholder)
            .is_some_and(Member::is_placeholder)
    });
    creator_may_invite && placeholder_is_free
}

#[cfg(test)]
mod tests;
