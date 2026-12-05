//! `AccountMailer` adapters: over SMTP, or only logging when the operator
//! set up no mail server.

use std::time::Duration;

use application::ports::AccountMailer;
use domain::User;
use lettre::message::Mailbox;
use lettre::message::header::ContentType;
use lettre::transport::smtp::authentication::Credentials;
use lettre::{AsyncSmtpTransport, AsyncTransport, Message, Tokio1Executor};

use super::SmtpSetupError;

/// How long one mail may take to send.
const TIMEOUT: Duration = Duration::from_secs(30);

/// How the connection to the SMTP server is protected.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SmtpSecurity {
    /// STARTTLS, usually on port 587; refuses servers without it.
    StartTls,
    /// TLS from the start, usually on port 465.
    Tls,
    /// None at all: only for a relay on the same host or network.
    None,
}

/// Where and as whom the server sends mail. Its `Debug` hides the
/// password.
#[derive(Clone)]
pub struct SmtpConfig {
    pub host: String,
    pub port: u16,
    pub security: SmtpSecurity,
    /// User name and password, if the server wants a login.
    pub credentials: Option<(String, String)>,
    /// The sender, such as `Schplitt <noreply@example.org>`.
    pub from: String,
    /// The server's `PUBLIC_URL`, for the links in the mails.
    pub public_url: String,
}

impl std::fmt::Debug for SmtpConfig {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("SmtpConfig")
            .field("host", &self.host)
            .field("port", &self.port)
            .field("security", &self.security)
            .field("user", &self.credentials.as_ref().map(|(user, _)| user))
            .field("from", &self.from)
            .field("public_url", &self.public_url)
            .finish_non_exhaustive()
    }
}

/// Sends the mails over SMTP in the background.
#[derive(Clone)]
pub struct SmtpAccountMailer {
    transport: AsyncSmtpTransport<Tokio1Executor>,
    from: Mailbox,
    public_url: String,
}

impl SmtpAccountMailer {
    /// Connects only when the first mail goes out.
    ///
    /// # Errors
    ///
    /// [`SmtpSetupError`] if the sender is no address or the host is
    /// unusable.
    pub fn new(config: SmtpConfig) -> Result<Self, SmtpSetupError> {
        let from = config
            .from
            .parse::<Mailbox>()
            .map_err(|_| SmtpSetupError::InvalidFrom(config.from.clone()))?;
        let builder = match config.security {
            SmtpSecurity::StartTls => {
                AsyncSmtpTransport::<Tokio1Executor>::starttls_relay(&config.host)?
            }
            SmtpSecurity::Tls => AsyncSmtpTransport::<Tokio1Executor>::relay(&config.host)?,
            SmtpSecurity::None => {
                AsyncSmtpTransport::<Tokio1Executor>::builder_dangerous(&config.host)
            }
        }
        .port(config.port)
        .timeout(Some(TIMEOUT));
        let builder = match config.credentials {
            Some((user, password)) => builder.credentials(Credentials::new(user, password)),
            None => builder,
        };
        Ok(Self {
            transport: builder.build(),
            from,
            public_url: config.public_url.trim_end_matches('/').to_owned(),
        })
    }

    /// Sends the mail in the background; failures are only logged, without
    /// the address and without the server's answer, which may quote it.
    fn send(&self, to: &str, mail: Mail) {
        let Ok(to) = to.parse::<Mailbox>() else {
            tracing::warn!(kind = mail.kind, "cannot mail an address lettre refuses");
            return;
        };
        let message = Message::builder()
            .from(self.from.clone())
            .to(to)
            .subject(mail.subject)
            .header(ContentType::TEXT_PLAIN)
            .body(mail.body);
        let message = match message {
            Ok(message) => message,
            Err(error) => {
                tracing::warn!(kind = mail.kind, %error, "cannot build a mail");
                return;
            }
        };
        let transport = self.transport.clone();
        tokio::spawn(async move {
            if let Err(error) = transport.send(message).await {
                tracing::warn!(
                    kind = mail.kind,
                    code = ?error.status().map(|code| code.to_string()),
                    permanent = error.is_permanent(),
                    timeout = error.is_timeout(),
                    "cannot send a mail"
                );
            }
        });
    }
}

impl AccountMailer for SmtpAccountMailer {
    fn account_waiting(&self, admins: &[String], user: &User) {
        for admin in admins {
            self.send(admin, waiting_mail(user, &self.public_url));
        }
    }

    fn account_approved(&self, user: &User) {
        if let Some(email) = &user.email {
            self.send(email, approved_mail(user, &self.public_url));
        }
    }

    fn account_rejected(&self, user: &User) {
        if let Some(email) = &user.email {
            self.send(email, rejected_mail(user));
        }
    }
}

/// Without a mail server: only logs that a mail would have gone out, so
/// the operator sees why none arrives.
#[derive(Debug, Clone, Copy, Default)]
pub struct LogOnlyAccountMailer;

impl AccountMailer for LogOnlyAccountMailer {
    fn account_waiting(&self, _admins: &[String], _user: &User) {
        tracing::info!("an account waits for approval; set SMTP_HOST to hear of it by mail");
    }

    fn account_approved(&self, _user: &User) {}

    fn account_rejected(&self, _user: &User) {}
}

/// A mail's text, and what it is about for the log.
#[derive(Debug, Clone, PartialEq, Eq)]
struct Mail {
    kind: &'static str,
    subject: String,
    body: String,
}

fn german(user: &User) -> bool {
    user.locale.starts_with("de")
}

/// To the admins, in both languages: Schplitt does not know theirs.
fn waiting_mail(user: &User, public_url: &str) -> Mail {
    let who = match &user.email {
        Some(email) => format!("{} <{email}>", user.display_name),
        None => user.display_name.clone(),
    };
    let link = format!("{public_url}/admin/accounts");
    Mail {
        kind: "account_waiting",
        subject: "Schplitt: Neues Konto wartet auf Freigabe / New account waiting for approval"
            .to_owned(),
        body: format!(
            "{who} hat sich bei Schplitt angemeldet und wartet auf deine Freigabe:\n\
             {link}\n\n\
             {who} signed up for Schplitt and is waiting for your approval:\n\
             {link}\n"
        ),
    }
}

fn approved_mail(user: &User, public_url: &str) -> Mail {
    let name = &user.display_name;
    if german(user) {
        Mail {
            kind: "account_approved",
            subject: "Dein Schplitt-Konto ist freigeschaltet".to_owned(),
            body: format!(
                "Hallo {name},\n\n\
                 dein Konto bei Schplitt ist freigeschaltet. Du kannst jetzt loslegen:\n\
                 {public_url}\n"
            ),
        }
    } else {
        Mail {
            kind: "account_approved",
            subject: "Your Schplitt account is ready".to_owned(),
            body: format!(
                "Hello {name},\n\n\
                 your Schplitt account has been approved. You can get started now:\n\
                 {public_url}\n"
            ),
        }
    }
}

fn rejected_mail(user: &User) -> Mail {
    let name = &user.display_name;
    if german(user) {
        Mail {
            kind: "account_rejected",
            subject: "Dein Schplitt-Konto wurde nicht freigeschaltet".to_owned(),
            body: format!(
                "Hallo {name},\n\n\
                 dein Konto bei Schplitt wurde nicht freigeschaltet und ist gelöscht.\n\
                 Bei Fragen wende dich an die Person, die Schplitt betreibt.\n"
            ),
        }
    } else {
        Mail {
            kind: "account_rejected",
            subject: "Your Schplitt account was not approved".to_owned(),
            body: format!(
                "Hello {name},\n\n\
                 your Schplitt account was not approved and has been deleted.\n\
                 If you have questions, ask whoever runs Schplitt.\n"
            ),
        }
    }
}

#[cfg(test)]
mod tests;
