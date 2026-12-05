//! Mail over SMTP: telling admins and users about accounts waiting for
//! approval (ADR 0004).

mod account_mailer;

pub use account_mailer::{LogOnlyAccountMailer, SmtpAccountMailer, SmtpConfig, SmtpSecurity};

#[derive(Debug, thiserror::Error)]
pub enum SmtpSetupError {
    #[error("SMTP_FROM must be an e-mail address, optionally with a name, got {0:?}")]
    InvalidFrom(String),
    #[error("cannot set up the SMTP connection")]
    Transport(#[from] lettre::transport::smtp::Error),
}
