//! How many notifications a server may send: per key for servers that
//! identified themselves, per IP address for the others. Each
//! notification counts, not each request.

use std::net::IpAddr;
use std::num::NonZeroU32;

use governor::{DefaultKeyedRateLimiter, Quota};

/// Who sent a request.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub enum Sender {
    /// A server with a key, by its name in the keys file.
    Server(String),
    /// A server without a key, by its address.
    Anonymous(IpAddr),
}

pub struct SenderLimits {
    servers: DefaultKeyedRateLimiter<String>,
    anonymous: DefaultKeyedRateLimiter<IpAddr>,
}

/// Notifications per minute; bursts may reach twice as many.
#[derive(Debug, Clone, Copy)]
pub struct PerMinute {
    pub servers: NonZeroU32,
    pub anonymous: NonZeroU32,
}

impl Default for PerMinute {
    fn default() -> Self {
        Self {
            servers: NonZeroU32::new(300).unwrap(),
            anonymous: NonZeroU32::new(30).unwrap(),
        }
    }
}

/// Bursts may reach this many minutes' worth.
const BURST_MINUTES: NonZeroU32 = NonZeroU32::new(2).unwrap();

impl SenderLimits {
    #[must_use]
    pub fn new(per_minute: PerMinute) -> Self {
        let quota = |rate: NonZeroU32| {
            Quota::per_minute(rate).allow_burst(rate.saturating_mul(BURST_MINUTES))
        };
        Self {
            servers: DefaultKeyedRateLimiter::keyed(quota(per_minute.servers)),
            anonymous: DefaultKeyedRateLimiter::keyed(quota(per_minute.anonymous)),
        }
    }

    /// Takes one notification from the sender's allowance; `false` if it
    /// is used up for now.
    #[must_use]
    pub fn allow(&self, sender: &Sender) -> bool {
        match sender {
            Sender::Server(name) => self.servers.check_key(name).is_ok(),
            Sender::Anonymous(address) => self.anonymous.check_key(address).is_ok(),
        }
    }

    /// Forgets senders that have been quiet, so the limiter stays small.
    pub fn forget_idle(&self) {
        self.servers.retain_recent();
        self.anonymous.retain_recent();
        self.servers.shrink_to_fit();
        self.anonymous.shrink_to_fit();
    }
}

#[cfg(test)]
mod tests;
