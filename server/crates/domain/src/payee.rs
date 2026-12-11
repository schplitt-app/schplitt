//! Where a user wants to be paid back (ADR 0011): a PayPal.Me name, an
//! IBAN with an optional account holder, and a Wero contact. Schplitt
//! moves no money; it only shows these to co-members who owe the user.

use std::fmt;

use crate::name::{Name, NameError};

/// Longest account holder, in characters.
pub const MAX_ACCOUNT_HOLDER_CHARS: usize = 70;

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum PayeeError {
    #[error("not a PayPal.Me name or link")]
    InvalidPayPalMe,
    #[error("not a valid IBAN")]
    InvalidIban,
    #[error("the account holder is empty, too long or has characters that are not shown")]
    InvalidAccountHolder,
    #[error("not an international phone number or an e-mail address")]
    InvalidWero,
    #[error("an account holder needs an IBAN")]
    HolderWithoutIban,
}

/// A PayPal.Me name: 1 to 20 letters and digits. Schplitt builds the link
/// from it, so no other address can get in.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct PayPalMe(String);

impl PayPalMe {
    /// Takes a name, or the user's own `paypal.me/<name>` link with or
    /// without `https://` and `www.`, a trailing amount or slash; keeps
    /// only the name.
    ///
    /// # Errors
    ///
    /// [`PayeeError::InvalidPayPalMe`] for anything else, such as another
    /// address.
    pub fn parse(input: &str) -> Result<Self, PayeeError> {
        let text = input.trim();
        let lower = text.to_ascii_lowercase();
        let name = if lower.contains('/') || lower.contains('.') {
            let rest = lower
                .strip_prefix("https://")
                .or_else(|| lower.strip_prefix("http://"))
                .unwrap_or(&lower);
            let rest = rest.strip_prefix("www.").unwrap_or(rest);
            let path = rest
                .strip_prefix("paypal.me/")
                .ok_or(PayeeError::InvalidPayPalMe)?;
            // The name in its own case: lowering ASCII keeps every byte
            // where it was.
            text[text.len() - path.len()..]
                .split(['/', '?', '#'])
                .next()
                .unwrap_or_default()
                .to_owned()
        } else {
            text.to_owned()
        };
        if (1..=20).contains(&name.len()) && name.chars().all(|c| c.is_ascii_alphanumeric()) {
            Ok(Self(name))
        } else {
            Err(PayeeError::InvalidPayPalMe)
        }
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    /// The link to the user's page, never with an amount.
    #[must_use]
    pub fn link(&self) -> String {
        format!("https://paypal.me/{}", self.0)
    }
}

/// An IBAN in its electronic form: capitals and digits, no spaces, with
/// the length of its country and valid check digits (ISO 13616).
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Iban(String);

impl Iban {
    /// Takes an IBAN as people write it, with spaces and in any case.
    ///
    /// # Errors
    ///
    /// [`PayeeError::InvalidIban`] if the country is unknown, the length
    /// does not fit it or the check digits are wrong.
    pub fn parse(input: &str) -> Result<Self, PayeeError> {
        let iban: String = input
            .chars()
            .filter(|c| !c.is_whitespace())
            .map(|c| c.to_ascii_uppercase())
            .collect();
        let valid = iban.is_ascii()
            && iban.len() >= 4
            && iban.chars().all(|c| c.is_ascii_alphanumeric())
            && iban[..2].chars().all(|c| c.is_ascii_uppercase())
            && iban[2..4].chars().all(|c| c.is_ascii_digit())
            && iban_length(&iban[..2]) == Some(iban.len())
            && mod97(&iban) == 1;
        if valid {
            Ok(Self(iban))
        } else {
            Err(PayeeError::InvalidIban)
        }
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

impl fmt::Display for Iban {
    /// In groups of four, as people read it.
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let chars: Vec<char> = self.0.chars().collect();
        let groups: Vec<String> = chars.chunks(4).map(|g| g.iter().collect()).collect();
        f.write_str(&groups.join(" "))
    }
}

/// The remainder of the IBAN, moved and turned into digits, divided by 97.
fn mod97(iban: &str) -> u32 {
    let moved = iban[4..].chars().chain(iban[..4].chars());
    let mut remainder = 0_u32;
    for c in moved {
        let value = c.to_digit(36).unwrap_or_default();
        remainder = if value < 10 {
            (remainder * 10 + value) % 97
        } else {
            (remainder * 100 + value) % 97
        };
    }
    remainder
}

/// The length of an IBAN of `country`, from the SWIFT IBAN registry.
fn iban_length(country: &str) -> Option<usize> {
    let length = match country {
        "NO" => 15,
        "BE" => 16,
        "DK" | "FI" | "FO" | "GL" | "NL" | "SD" => 18,
        "MK" | "SI" => 19,
        "AT" | "BA" | "EE" | "KZ" | "LT" | "LU" | "XK" => 20,
        "CH" | "CR" | "HR" | "LI" | "LV" => 21,
        "BG" | "BH" | "DE" | "GB" | "GE" | "IE" | "ME" | "RS" | "VA" => 22,
        "AE" | "GI" | "IL" | "IQ" | "OM" | "TL" => 23,
        "AD" | "CZ" | "ES" | "MD" | "PK" | "RO" | "SA" | "SE" | "SK" | "TN" | "VG" => 24,
        "LY" | "PT" | "ST" => 25,
        "IS" | "TR" => 26,
        "FR" | "GR" | "IT" | "MC" | "MR" | "SM" => 27,
        "AL" | "AZ" | "BY" | "CY" | "DO" | "GT" | "HU" | "LB" | "PL" | "SV" => 28,
        "BR" | "EG" | "PS" | "QA" | "UA" => 29,
        "JO" | "KW" | "MU" => 30,
        "MT" | "SC" => 31,
        "LC" => 32,
        "RU" => 33,
        _ => return None,
    };
    Some(length)
}

/// A Wero contact: an international phone number (E.164) or an e-mail
/// address.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct WeroContact(String);

impl WeroContact {
    /// A phone number starting with `+` or `00`, spaces, dashes, dots and
    /// brackets allowed, becomes `+` and digits; anything with an `@` is
    /// an e-mail address.
    ///
    /// # Errors
    ///
    /// [`PayeeError::InvalidWero`] for anything else, such as a national
    /// number without its country code.
    pub fn parse(input: &str) -> Result<Self, PayeeError> {
        let text = input.trim();
        if text.contains('@') {
            let mut parts = text.split('@');
            let (Some(local), Some(domain), None) = (parts.next(), parts.next(), parts.next())
            else {
                return Err(PayeeError::InvalidWero);
            };
            let valid = text.len() <= 254
                && !local.is_empty()
                && !text.chars().any(char::is_whitespace)
                && domain
                    .split_once('.')
                    .is_some_and(|(head, tail)| !head.is_empty() && !tail.is_empty())
                && !domain.ends_with('.');
            return if valid {
                Ok(Self(text.to_owned()))
            } else {
                Err(PayeeError::InvalidWero)
            };
        }
        let rest = text
            .strip_prefix('+')
            .or_else(|| text.strip_prefix("00"))
            .ok_or(PayeeError::InvalidWero)?;
        // "+49 (0)170 …": the national trunk zero is not part of the
        // international number.
        let rest = rest.replacen("(0)", "", 1);
        if rest
            .chars()
            .any(|c| !(c.is_ascii_digit() || " -./()".contains(c)))
        {
            return Err(PayeeError::InvalidWero);
        }
        let digits: String = rest.chars().filter(char::is_ascii_digit).collect();
        if (7..=15).contains(&digits.len()) && !digits.starts_with('0') {
            Ok(Self(format!("+{digits}")))
        } else {
            Err(PayeeError::InvalidWero)
        }
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

/// Everything a user saved to get paid back; each part optional.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct PayeeDetails {
    paypal_me: Option<PayPalMe>,
    iban: Option<Iban>,
    account_holder: Option<Name>,
    wero: Option<WeroContact>,
}

impl PayeeDetails {
    /// # Errors
    ///
    /// [`PayeeError::HolderWithoutIban`] if there is an account holder but
    /// no IBAN.
    pub fn new(
        paypal_me: Option<PayPalMe>,
        iban: Option<Iban>,
        account_holder: Option<Name>,
        wero: Option<WeroContact>,
    ) -> Result<Self, PayeeError> {
        if account_holder.is_some() && iban.is_none() {
            return Err(PayeeError::HolderWithoutIban);
        }
        Ok(Self {
            paypal_me,
            iban,
            account_holder,
            wero,
        })
    }

    /// Checks an account holder like a name, at most
    /// [`MAX_ACCOUNT_HOLDER_CHARS`] long.
    ///
    /// # Errors
    ///
    /// [`PayeeError::InvalidAccountHolder`] if it is no such name.
    pub fn parse_account_holder(input: &str) -> Result<Name, PayeeError> {
        Name::parse_at_most(input, MAX_ACCOUNT_HOLDER_CHARS)
            .map_err(|_: NameError| PayeeError::InvalidAccountHolder)
    }

    #[must_use]
    pub const fn paypal_me(&self) -> Option<&PayPalMe> {
        self.paypal_me.as_ref()
    }

    #[must_use]
    pub const fn iban(&self) -> Option<&Iban> {
        self.iban.as_ref()
    }

    #[must_use]
    pub const fn account_holder(&self) -> Option<&Name> {
        self.account_holder.as_ref()
    }

    #[must_use]
    pub const fn wero(&self) -> Option<&WeroContact> {
        self.wero.as_ref()
    }

    /// Whether nothing is saved; such details are deleted.
    #[must_use]
    pub const fn is_empty(&self) -> bool {
        self.paypal_me.is_none() && self.iban.is_none() && self.wero.is_none()
    }
}

#[cfg(test)]
mod tests;
