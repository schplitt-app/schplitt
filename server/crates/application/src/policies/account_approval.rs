//! Policy: who may use Schplitt when new accounts need an admin's approval
//! (ADR 0004), and who the admins are.

use domain::User;

/// Whether new accounts wait for approval, and the admins' e-mail
/// addresses. Admins need no approval and decide about the others.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct AccountApproval {
    required: bool,
    /// Lowercase, so that comparing ignores case.
    admins: Vec<String>,
}

impl AccountApproval {
    /// `admins` are e-mail addresses; empty ones are dropped.
    #[must_use]
    pub fn new(required: bool, admins: impl IntoIterator<Item = String>) -> Self {
        let mut admins: Vec<String> = admins
            .into_iter()
            .map(|admin| admin.trim().to_lowercase())
            .filter(|admin| !admin.is_empty())
            .collect();
        admins.sort();
        admins.dedup();
        Self { required, admins }
    }

    /// Whether new accounts wait for approval.
    #[must_use]
    pub fn required(&self) -> bool {
        self.required
    }

    /// The admins' e-mail addresses, in lowercase.
    #[must_use]
    pub fn admins(&self) -> &[String] {
        &self.admins
    }

    /// Whether `user`'s verified address is an admin's.
    #[must_use]
    pub fn is_admin(&self, user: &User) -> bool {
        user.email
            .as_deref()
            .is_some_and(|email| self.is_admin_email(email))
    }

    /// Whether `user` may use Schplitt, rather than only see that their
    /// account waits.
    #[must_use]
    pub fn may_use(&self, user: &User) -> bool {
        !self.required || user.approved || self.is_admin(user)
    }

    /// Whether a new account with this address needs no approval.
    #[must_use]
    pub fn approved_from_start(&self, email: Option<&str>) -> bool {
        !self.required || email.is_some_and(|email| self.is_admin_email(email))
    }

    fn is_admin_email(&self, email: &str) -> bool {
        self.admins
            .binary_search(&email.trim().to_lowercase())
            .is_ok()
    }
}

#[cfg(test)]
mod tests;
