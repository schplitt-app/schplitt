//! Why a use case within a group did not succeed.

use chrono::TimeDelta;
use domain::{EntryError, ReminderError};

use crate::ports::{RepositoryError, WriteError};

#[derive(Debug, thiserror::Error)]
pub enum GroupError {
    /// The group or member does not exist, or the user is not a member of
    /// the group; the two are not told apart.
    #[error("not found")]
    NotFound,
    /// The user is a member but may not do this (ADR 0004).
    #[error("not allowed")]
    Forbidden,
    /// Someone changed it since the given version was read.
    #[error("the version is outdated")]
    VersionConflict,
    /// The group would be left without an owner.
    #[error("the group would have no owner")]
    LastOwner,
    /// The base currency cannot change once the group has expenses or
    /// payments.
    #[error("the group has expenses or payments")]
    HasEntries,
    /// Only placeholders can be renamed; users bring their name from the
    /// identity provider.
    #[error("only placeholders can be renamed")]
    NotAPlaceholder,
    /// Only people with an account can own a group.
    #[error("placeholders cannot be owners")]
    PlaceholderCannotOwn,
    /// Another category of the group has this name, ignoring case.
    #[error("the name is taken")]
    CategoryNameTaken,
    /// Built-in categories cannot be renamed or deleted.
    #[error("built-in categories cannot change")]
    BuiltInCategory,
    /// The amount, exchange rate or split of an expense is not valid.
    #[error(transparent)]
    InvalidEntry(#[from] EntryError),
    /// An expense names someone who is not a member of the group. An
    /// edited expense may keep removed members it already had.
    #[error("not a member of the group")]
    UnknownMember,
    /// The category is deleted or belongs to another group.
    #[error("the category is not available")]
    UnknownCategory,
    /// The group's base currency changed while the expense was saved.
    #[error("the base currency changed")]
    BaseCurrencyChanged,
    /// Something else already has the ID a client chose for a new
    /// expense, payment, category, placeholder or receipt.
    #[error("the ID is taken")]
    IdTaken,
    /// The file is not a JPEG, PNG, HEIC or PDF.
    #[error("not a receipt")]
    NotAReceipt,
    /// The file is larger than the server takes.
    #[error("the receipt is too large")]
    ReceiptTooLarge,
    /// The expense has as many receipts as it may have.
    #[error("too many receipts")]
    TooManyReceipts,
    /// The user added as many receipts as the server allows within an
    /// hour; they may add another after the wait.
    #[error("too many uploads")]
    TooManyUploads(TimeDelta),
    /// The group has as many current members as it may have
    /// ([`domain::Group::MAX_MEMBERS`]).
    #[error("the group is full")]
    GroupFull,
    /// The user is in as many groups as the server allows
    /// ([`crate::use_cases::Limits`]).
    #[error("too many groups")]
    TooManyGroups,
    /// The group has as many live invites as it may have
    /// ([`domain::Invite::MAX_LIVE_PER_GROUP`]).
    #[error("too many invites")]
    TooManyInvites,
    /// A placeholder, the sender or someone outside the group cannot be
    /// reminded to pay.
    #[error("the member cannot be reminded")]
    NotRemindable,
    /// Nobody the reminder is for pays anything in the settlement.
    #[error("nothing is owed")]
    NothingOwed,
    /// The sender reminded everyone the reminder is for recently; the
    /// first of them can be reminded again after this long.
    #[error("reminded recently")]
    RemindedRecently(TimeDelta),
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

impl From<ReminderError> for GroupError {
    fn from(error: ReminderError) -> Self {
        match error {
            ReminderError::NotRemindable => Self::NotRemindable,
            ReminderError::NothingOwed => Self::NothingOwed,
        }
    }
}

impl From<WriteError> for GroupError {
    fn from(error: WriteError) -> Self {
        match error {
            WriteError::NotFound => Self::NotFound,
            WriteError::VersionConflict => Self::VersionConflict,
            WriteError::LastOwner => Self::LastOwner,
            WriteError::HasEntries => Self::HasEntries,
            WriteError::CategoryNameTaken => Self::CategoryNameTaken,
            WriteError::CategoryUnavailable => Self::UnknownCategory,
            WriteError::MemberRemoved | WriteError::MemberUnknown => Self::UnknownMember,
            WriteError::BaseCurrencyChanged => Self::BaseCurrencyChanged,
            WriteError::IdTaken => Self::IdTaken,
            WriteError::TooManyReceipts => Self::TooManyReceipts,
            WriteError::Storage(error) => Self::Storage(error),
        }
    }
}

/// Fails with [`GroupError::Forbidden`] unless `allowed`.
pub(crate) fn ensure(allowed: bool) -> Result<(), GroupError> {
    if allowed {
        Ok(())
    } else {
        Err(GroupError::Forbidden)
    }
}

/// Fails with [`GroupError::VersionConflict`] unless the request is based
/// on the current version.
pub(crate) fn ensure_version(current: i64, requested: i64) -> Result<(), GroupError> {
    if current == requested {
        Ok(())
    } else {
        Err(GroupError::VersionConflict)
    }
}
