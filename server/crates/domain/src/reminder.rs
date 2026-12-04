//! Payment reminders: a member asks others to pay what the settlement
//! says they owe (ADR 0008).

use crate::member::{Member, MemberId};
use crate::settlement::Transfer;

/// A member reminds the same person in a group at most once in this many
/// hours.
pub const REMINDER_INTERVAL_HOURS: u32 = 24;

/// Whom a member asks to pay.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ReminderTarget {
    /// One member who pays the sender in the settlement.
    One(MemberId),
    /// Every member who pays in the settlement.
    Everyone,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum ReminderError {
    /// The member is a placeholder, the sender or not in the group.
    #[error("the member cannot be reminded")]
    NotRemindable,
    /// Nobody the reminder is for pays anything in the settlement.
    #[error("nothing is owed")]
    NothingOwed,
}

/// The members to remind, in ascending order: those of `target` who pay
/// in `transfers` and have an account, other than `sender`. `members` are
/// the group's current members.
///
/// # Errors
///
/// [`ReminderError::NotRemindable`] if a single target is not a member
/// with an account or is the sender, [`ReminderError::NothingOwed`] if
/// nobody is left.
pub fn members_to_remind(
    sender: MemberId,
    target: ReminderTarget,
    transfers: &[Transfer],
    members: &[Member],
) -> Result<Vec<MemberId>, ReminderError> {
    let remindable = |id: MemberId| {
        id != sender
            && members
                .iter()
                .any(|member| member.id == id && !member.is_placeholder())
    };
    let mut debtors: Vec<MemberId> = match target {
        ReminderTarget::One(member) => {
            if !remindable(member) {
                return Err(ReminderError::NotRemindable);
            }
            transfers
                .iter()
                .filter(|transfer| transfer.from == member && transfer.to == sender)
                .map(|transfer| transfer.from)
                .collect()
        }
        ReminderTarget::Everyone => transfers
            .iter()
            .map(|transfer| transfer.from)
            .filter(|&member| remindable(member))
            .collect(),
    };
    debtors.sort_unstable();
    debtors.dedup();
    if debtors.is_empty() {
        return Err(ReminderError::NothingOwed);
    }
    Ok(debtors)
}

#[cfg(test)]
mod tests;
