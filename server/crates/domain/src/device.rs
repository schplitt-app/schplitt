//! Devices: app installations that receive push notifications, and what
//! they want to be notified about (ADR 0008).

use std::fmt;

use url::Url;
use uuid::Uuid;

use crate::user::UserId;

/// A user keeps at most this many devices; registering another one drops
/// the one seen longest ago.
pub const MAX_DEVICES_PER_USER: usize = 10;

/// The longest token or endpoint a device may register.
pub const MAX_PUSH_TOKEN_CHARS: usize = 2048;

/// Identifies a device. IDs are UUID version 7; the app chooses its own,
/// so registering again names the same device.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeviceId(Uuid);

impl DeviceId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl fmt::Display for DeviceId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// How a notification reaches a device.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Transport {
    /// Firebase Cloud Messaging, through the push gateway.
    Fcm,
    /// Apple Push Notification service, through the push gateway.
    Apns,
    /// APNs for development builds of the iOS app.
    ApnsSandbox,
    /// Web Push to the endpoint of the device's UnifiedPush distributor.
    UnifiedPush,
}

/// The keys a UnifiedPush device encrypts its messages with (RFC 8291).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct WebPushKeys {
    p256dh: [u8; 65],
    auth: [u8; 16],
}

impl WebPushKeys {
    /// # Errors
    ///
    /// [`PushAddressError::InvalidKeys`] unless `p256dh` is an uncompressed
    /// P-256 public key (65 bytes starting with 4) and `auth` has 16 bytes.
    pub fn new(p256dh: &[u8], auth: &[u8]) -> Result<Self, PushAddressError> {
        let p256dh: [u8; 65] = p256dh
            .try_into()
            .map_err(|_| PushAddressError::InvalidKeys)?;
        let auth = auth.try_into().map_err(|_| PushAddressError::InvalidKeys)?;
        if p256dh[0] != 4 {
            return Err(PushAddressError::InvalidKeys);
        }
        Ok(Self { p256dh, auth })
    }

    /// The device's public key, an uncompressed P-256 point.
    #[must_use]
    pub const fn p256dh(&self) -> &[u8; 65] {
        &self.p256dh
    }

    /// The device's authentication secret.
    #[must_use]
    pub const fn auth(&self) -> &[u8; 16] {
        &self.auth
    }
}

/// Where a device receives its notifications.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PushAddress {
    transport: Transport,
    token: String,
    keys: Option<WebPushKeys>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum PushAddressError {
    /// An FCM token is not printable ASCII, an APNs token not hexadecimal,
    /// or either is empty or too long.
    #[error("not a push token")]
    InvalidToken,
    /// A UnifiedPush endpoint is not an HTTPS URL with a host, or has
    /// credentials or a fragment.
    #[error("not a push endpoint")]
    InvalidEndpoint,
    #[error("not Web Push keys")]
    InvalidKeys,
    /// UnifiedPush needs Web Push keys, and only UnifiedPush has them.
    #[error("Web Push keys belong to UnifiedPush")]
    KeysMismatch,
}

impl PushAddress {
    /// `token` is the FCM or APNs token, or the UnifiedPush endpoint.
    ///
    /// # Errors
    ///
    /// [`PushAddressError`] for a token or endpoint that does not fit the
    /// transport, or keys given or missing for the wrong transport.
    pub fn new(
        transport: Transport,
        token: &str,
        keys: Option<WebPushKeys>,
    ) -> Result<Self, PushAddressError> {
        if (transport == Transport::UnifiedPush) != keys.is_some() {
            return Err(PushAddressError::KeysMismatch);
        }
        // Printable ASCII only: no spaces or line breaks, which URL
        // parsing would drop without a word.
        let fits = |token: &str| {
            !token.is_empty()
                && token.len() <= MAX_PUSH_TOKEN_CHARS
                && token.bytes().all(|b| b.is_ascii_graphic())
        };
        let token = match transport {
            Transport::Fcm if fits(token) => token.to_owned(),
            Transport::Apns | Transport::ApnsSandbox
                if fits(token) && token.bytes().all(|b| b.is_ascii_hexdigit()) =>
            {
                token.to_ascii_lowercase()
            }
            Transport::UnifiedPush => endpoint(token)
                .filter(|endpoint| fits(endpoint))
                .ok_or(PushAddressError::InvalidEndpoint)?,
            _ => return Err(PushAddressError::InvalidToken),
        };
        Ok(Self {
            transport,
            token,
            keys,
        })
    }

    #[must_use]
    pub const fn transport(&self) -> Transport {
        self.transport
    }

    /// The FCM token, the APNs token in lower case, or the UnifiedPush
    /// endpoint in its normal form.
    #[must_use]
    pub fn token(&self) -> &str {
        &self.token
    }

    /// Only for UnifiedPush.
    #[must_use]
    pub const fn web_push_keys(&self) -> Option<&WebPushKeys> {
        self.keys.as_ref()
    }
}

/// An HTTPS URL with a host and without credentials or fragment, in its
/// normal form (e.g. a lower-case host), so one endpoint has one spelling.
/// Which addresses it may reach is decided when a message is sent, after
/// the host is resolved.
fn endpoint(token: &str) -> Option<String> {
    if !token.bytes().all(|b| b.is_ascii_graphic()) {
        return None;
    }
    let url = Url::parse(token).ok()?;
    let fits = url.scheme() == "https"
        && url.host().is_some()
        && url.username().is_empty()
        && url.password().is_none()
        && url.fragment().is_none();
    fits.then(|| url.into())
}

/// The kinds of events a device is notified about. Members are only
/// notified about expenses and payments they take part in, and never
/// about what they did themselves.
#[expect(
    clippy::struct_excessive_bools,
    reason = "one switch per kind of event"
)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NotificationSettings {
    /// Someone recorded an expense.
    pub new_expenses: bool,
    /// Someone changed or deleted an expense.
    pub changed_expenses: bool,
    /// Someone recorded, changed or deleted a payment.
    pub payments: bool,
    /// Someone joined the group through an invite.
    pub new_members: bool,
    /// Someone asks the user to pay what they owe.
    pub payment_reminders: bool,
}

impl Default for NotificationSettings {
    /// All on: allowing notifications on the phone already says yes.
    fn default() -> Self {
        Self {
            new_expenses: true,
            changed_expenses: true,
            payments: true,
            new_members: true,
            payment_reminders: true,
        }
    }
}

/// An app installation of a user.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Device {
    pub id: DeviceId,
    pub user: UserId,
    pub address: PushAddress,
    pub notifications: NotificationSettings,
}

#[cfg(test)]
mod tests;
