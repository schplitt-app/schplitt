//! Use case: turn a verified identity into a Schplitt user. Users are
//! created on their first request (ADR 0002); afterwards only their
//! e-mail follows the identity provider (ADR 0004). If new accounts need
//! approval, the admins hear of each one by mail (ADR 0004).

use std::sync::Arc;

use domain::User;
use domain::name::{MAX_NAME_CHARS, is_invisible};

use crate::policies::AccountApproval;
use crate::ports::{AccountMailer, NewUser, RepositoryError, UserRepository, VerifiedIdentity};

/// Longest e-mail address the database accepts (RFC 5321 path limit).
const MAX_EMAIL_CHARS: usize = 254;
/// Used when the provider sends neither a name nor a user name.
const FALLBACK_DISPLAY_NAME: &str = "User";
const DEFAULT_LOCALE: &str = "en";

/// Turns a verified identity into a Schplitt user (just-in-time provisioning).
pub struct IdentifyUser {
    users: Arc<dyn UserRepository>,
    approval: AccountApproval,
    mailer: Arc<dyn AccountMailer>,
}

impl IdentifyUser {
    #[must_use]
    pub fn new(
        users: Arc<dyn UserRepository>,
        approval: AccountApproval,
        mailer: Arc<dyn AccountMailer>,
    ) -> Self {
        Self {
            users,
            approval,
            mailer,
        }
    }

    /// The user; `None` if an admin declined this identity (ADR 0004).
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the user cannot be loaded or stored.
    pub async fn execute(
        &self,
        identity: &VerifiedIdentity,
    ) -> Result<Option<User>, RepositoryError> {
        let email = email(identity.email.as_deref());
        let profile = NewUser {
            issuer: identity.issuer.clone(),
            subject: identity.subject.clone(),
            display_name: display_name(identity),
            approved: self.approval.approved_from_start(email.as_deref()),
            email,
            locale: locale(identity.locale.as_deref()),
        };
        let Some(upserted) = self.users.upsert_by_identity(&profile).await? else {
            return Ok(None);
        };
        if upserted.created && !upserted.user.approved {
            self.mailer
                .account_waiting(self.approval.admins(), &upserted.user);
        }
        Ok(Some(upserted.user))
    }
}

/// The full name, else the user name, without control characters (the
/// database rejects NUL) or text direction characters (other members see
/// the name), cut to what the database stores.
fn display_name(identity: &VerifiedIdentity) -> String {
    [&identity.name, &identity.preferred_username]
        .into_iter()
        .flatten()
        .map(|name| {
            name.chars()
                .filter(|&c| !is_invisible(c))
                .collect::<String>()
        })
        .map(|name| name.trim().to_owned())
        .find(|name| !name.is_empty())
        .unwrap_or_else(|| FALLBACK_DISPLAY_NAME.to_owned())
        .chars()
        .take(MAX_NAME_CHARS)
        .collect()
}

/// The verified address, unless the database could not store it; a user
/// without an e-mail beats a user who can never sign in.
fn email(claim: Option<&str>) -> Option<String> {
    claim
        .filter(|email| email.chars().count() <= MAX_EMAIL_CHARS)
        .filter(|email| !email.chars().any(char::is_control))
        .map(str::to_owned)
}

/// Normalises a locale claim such as `de`, `de-de` or `de_DE` to `de` or
/// `de-DE`; anything else becomes English.
fn locale(claim: Option<&str>) -> String {
    let Some(claim) = claim else {
        return DEFAULT_LOCALE.to_owned();
    };
    let mut parts = claim.split(['-', '_']);
    let language = parts.next().unwrap_or_default();
    let region = parts.next();
    let is_letters =
        |part: &str, len| part.len() == len && part.bytes().all(|b| b.is_ascii_alphabetic());
    if !is_letters(language, 2) || parts.next().is_some() {
        return DEFAULT_LOCALE.to_owned();
    }
    match region {
        Some(region) if is_letters(region, 2) => {
            format!(
                "{}-{}",
                language.to_ascii_lowercase(),
                region.to_ascii_uppercase()
            )
        }
        _ => language.to_ascii_lowercase(),
    }
}

#[cfg(test)]
mod tests;
