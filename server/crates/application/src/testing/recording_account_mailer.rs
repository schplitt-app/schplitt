//! An `AccountMailer` that records the mails instead of sending them.

use std::sync::Mutex;

use domain::{User, UserId};

use crate::ports::AccountMailer;

/// A mail the use cases asked for.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum AccountMail {
    Waiting { admins: Vec<String>, user: UserId },
    Approved(UserId),
    Rejected(UserId),
}

#[derive(Default)]
pub struct RecordingAccountMailer {
    sent: Mutex<Vec<AccountMail>>,
}

impl RecordingAccountMailer {
    /// The mails asked for so far, oldest first.
    ///
    /// # Panics
    ///
    /// If a test panicked while holding the lock.
    #[must_use]
    pub fn sent(&self) -> Vec<AccountMail> {
        self.sent.lock().unwrap().clone()
    }

    fn record(&self, mail: AccountMail) {
        self.sent.lock().unwrap().push(mail);
    }
}

impl AccountMailer for RecordingAccountMailer {
    fn account_waiting(&self, admins: &[String], user: &User) {
        self.record(AccountMail::Waiting {
            admins: admins.to_vec(),
            user: user.id,
        });
    }

    fn account_approved(&self, user: &User) {
        self.record(AccountMail::Approved(user.id));
    }

    fn account_rejected(&self, user: &User) {
        self.record(AccountMail::Rejected(user.id));
    }
}
