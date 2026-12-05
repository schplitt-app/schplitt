//! Port: e-mail about accounts waiting for approval (ADR 0004).

use domain::User;

/// Sends the mails in the background: the methods return at once, and a
/// mail that cannot be sent is only logged. Users without an e-mail
/// address get none.
pub trait AccountMailer: Send + Sync {
    /// Tells the `admins` (e-mail addresses) that `user` signed up and
    /// waits for approval.
    fn account_waiting(&self, admins: &[String], user: &User);

    /// Tells `user` that an admin approved their account.
    fn account_approved(&self, user: &User);

    /// Tells `user` that an admin declined their account and deleted it.
    fn account_rejected(&self, user: &User);
}
