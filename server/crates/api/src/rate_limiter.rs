//! Limits how often one client calls an endpoint, keyed by IP address
//! (ADR 0004). Invite tokens cannot be guessed; the limit keeps clients
//! from flooding the endpoints anyone may call.

use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr};
use std::num::NonZeroU32;
use std::time::Duration;

use axum::extract::ConnectInfo;
use axum::http::request::Parts;
use governor::clock::Clock;
use governor::{DefaultKeyedRateLimiter, Quota};

use crate::trusted_proxies::TrustedProxies;

/// Where the client's address comes from.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ClientAddress {
    /// The TCP peer: clients reach the server directly.
    Peer,
    /// The last address in `X-Forwarded-For`, which a reverse proxy such as
    /// Caddy sets, if the peer is one of these proxies; else the peer.
    /// Clients that reach the server past the proxies could otherwise
    /// claim any address.
    ForwardedFor(TrustedProxies),
}

pub struct RateLimiter {
    limiter: DefaultKeyedRateLimiter<IpAddr>,
    address: ClientAddress,
}

/// Invite requests a client may send at once.
const INVITE_BURST: NonZeroU32 = NonZeroU32::new(20).unwrap();
/// After a burst, one more invite request every this often.
const INVITE_PERIOD: Duration = Duration::from_secs(3);

impl RateLimiter {
    #[must_use]
    pub fn new(quota: Quota, address: ClientAddress) -> Self {
        Self {
            limiter: DefaultKeyedRateLimiter::keyed(quota),
            address,
        }
    }

    /// For previewing and accepting invites: 20 at once, then one every 3
    /// seconds.
    #[must_use]
    pub fn for_invites(address: ClientAddress) -> Self {
        Self::new(
            Quota::with_period(INVITE_PERIOD)
                .unwrap_or_else(|| unreachable!("the period is not zero"))
                .allow_burst(INVITE_BURST),
            address,
        )
    }

    /// Forgets clients whose limit has refilled; call it regularly so the
    /// table does not keep every address it ever saw.
    pub fn forget_idle_clients(&self) {
        self.limiter.retain_recent();
        self.limiter.shrink_to_fit();
    }

    /// Counts a request; `Err` says how long the client has to wait.
    pub(crate) fn check(&self, parts: &Parts) -> Result<(), Duration> {
        let client = client_key(self.client_address(parts));
        self.limiter
            .check_key(&client)
            .map_err(|not_until| not_until.wait_time_from(self.limiter.clock().now()))
    }

    fn client_address(&self, parts: &Parts) -> IpAddr {
        let peer = parts
            .extensions
            .get::<ConnectInfo<SocketAddr>>()
            .map(|ConnectInfo(peer)| peer.ip());
        let forwarded = match &self.address {
            // Without a peer (in tests), the header is all there is.
            ClientAddress::ForwardedFor(proxies)
                if peer.is_none_or(|peer| proxies.trusts(peer)) =>
            {
                last_forwarded_for(parts)
            }
            ClientAddress::Peer | ClientAddress::ForwardedFor(_) => None,
        };
        forwarded
            .or(peer)
            // Without an address, all such requests share one limit.
            .unwrap_or(IpAddr::V4(Ipv4Addr::UNSPECIFIED))
    }
}

/// Limits how often one user's AI agents write (ADR 0012), so a runaway
/// agent can neither flood a group with entries nor its members with
/// notifications.
pub struct UserRateLimiter {
    limiter: DefaultKeyedRateLimiter<uuid::Uuid>,
}

/// Writes one user's agents may make at once.
const AGENT_WRITE_BURST: NonZeroU32 = NonZeroU32::new(30).unwrap();
/// After a burst, one more every this often: 30 an hour.
const AGENT_WRITE_PERIOD: Duration = Duration::from_mins(2);

impl UserRateLimiter {
    /// 30 writes at once, then one every 2 minutes.
    #[must_use]
    pub fn for_agent_writes() -> Self {
        Self {
            limiter: DefaultKeyedRateLimiter::keyed(
                Quota::with_period(AGENT_WRITE_PERIOD)
                    .unwrap_or_else(|| unreachable!("the period is not zero"))
                    .allow_burst(AGENT_WRITE_BURST),
            ),
        }
    }

    /// Counts a write; `Err` says how long the user's agents have to wait.
    pub(crate) fn check(&self, user: uuid::Uuid) -> Result<(), Duration> {
        self.limiter
            .check_key(&user)
            .map_err(|not_until| not_until.wait_time_from(self.limiter.clock().now()))
    }

    /// As [`RateLimiter::forget_idle_clients`].
    pub fn forget_idle_users(&self) {
        self.limiter.retain_recent();
        self.limiter.shrink_to_fit();
    }
}

/// The address the nearest proxy added: the last entry of the last
/// `X-Forwarded-For` header. Entries before it come from the client. Some
/// proxies add the port (`192.0.2.1:4000`, `[2001:db8::1]:4000`).
fn last_forwarded_for(parts: &Parts) -> Option<IpAddr> {
    let entry = parts
        .headers
        .get_all("x-forwarded-for")
        .iter()
        .next_back()?
        .to_str()
        .ok()?
        .rsplit(',')
        .next()?
        .trim();
    entry
        .parse()
        .ok()
        .or_else(|| entry.parse::<SocketAddr>().ok().map(|address| address.ip()))
}

/// One IPv6 client usually holds a whole /64 network, so its addresses
/// share one limit. IPv4 addresses written as IPv6 count as IPv4.
fn client_key(address: IpAddr) -> IpAddr {
    match address.to_canonical() {
        IpAddr::V6(v6) => {
            let network = v6.to_bits() & !u128::from(u64::MAX);
            IpAddr::V6(Ipv6Addr::from_bits(network))
        }
        v4 @ IpAddr::V4(_) => v4,
    }
}

#[cfg(test)]
mod tests;
