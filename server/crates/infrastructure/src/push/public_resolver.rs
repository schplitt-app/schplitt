//! Keeps Web Push away from the server's own network. Members choose
//! UnifiedPush endpoints, so without this check, anyone could make the
//! server send requests to its database, router or cloud metadata
//! service. The resolver returns only public addresses, and the HTTP
//! client connects to those, so a name cannot resolve to a public
//! address for the check and to a private one for the connection.
//! Hosts an operator allows, such as their own ntfy in the home network,
//! may resolve to any address.

use std::collections::HashSet;
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr};
use std::sync::Arc;

use reqwest::dns::{Addrs, Name, Resolve, Resolving};
use url::{Host, Url};

#[derive(Debug, Clone, Default)]
pub struct PublicResolver {
    /// Lower-case host names, and IP addresses as URLs write them.
    allowed: Arc<HashSet<String>>,
}

#[derive(Debug, thiserror::Error)]
#[error("the push endpoint's host has no public address")]
struct NoPublicAddress;

impl PublicResolver {
    /// `allowed` names hosts that may resolve to any address, such as
    /// `ntfy.home.example`, `192.168.1.5` or `fd00::5`.
    #[must_use]
    pub fn new(allowed: impl IntoIterator<Item = String>) -> Self {
        Self {
            allowed: Arc::new(allowed.into_iter().filter_map(|h| as_in_url(&h)).collect()),
        }
    }

    /// Whether the URL's host may be reached, as far as it can be told
    /// without resolving it: a domain is checked when it is resolved.
    pub(super) fn allows(&self, url: &Url) -> bool {
        let allowed = || {
            url.host_str()
                .is_some_and(|host| self.allowed.contains(host))
        };
        match url.host() {
            Some(Host::Domain(_)) => true,
            Some(Host::Ipv4(ip)) => is_public(IpAddr::V4(ip)) || allowed(),
            Some(Host::Ipv6(ip)) => is_public(IpAddr::V6(ip)) || allowed(),
            None => false,
        }
    }
}

/// The host as URLs write it: names in lower case, IPv6 addresses
/// compressed and in brackets.
fn as_in_url(host: &str) -> Option<String> {
    let host = host.trim();
    if host.is_empty() {
        return None;
    }
    let bare = host.trim_start_matches('[').trim_end_matches(']');
    Some(match bare.parse::<IpAddr>() {
        Ok(IpAddr::V4(ip)) => ip.to_string(),
        Ok(IpAddr::V6(ip)) => format!("[{ip}]"),
        Err(_) => host.to_ascii_lowercase(),
    })
}

impl Resolve for PublicResolver {
    fn resolve(&self, name: Name) -> Resolving {
        let host = name.as_str().to_ascii_lowercase();
        let allowed = self.allowed.contains(&host);
        Box::pin(async move {
            let addresses: Vec<SocketAddr> = tokio::net::lookup_host((host.as_str(), 0))
                .await?
                .filter(|address| allowed || is_public(address.ip()))
                .collect();
            if addresses.is_empty() {
                return Err(NoPublicAddress.into());
            }
            Ok(Box::new(addresses.into_iter()) as Addrs)
        })
    }
}

/// Whether the address is on the public internet: not loopback, private,
/// link-local, shared (CGNAT), multicast, reserved or for documentation.
/// IPv6 addresses that embed an IPv4 address count as that address.
pub(super) fn is_public(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(ip) => is_public_v4(ip),
        IpAddr::V6(ip) => match embedded_v4(ip) {
            Some(v4) => is_public_v4(v4),
            None => is_public_v6(ip),
        },
    }
}

fn is_public_v4(ip: Ipv4Addr) -> bool {
    let [a, b, c, _] = ip.octets();
    let special = a == 0 // "this network"
        || a == 10
        || a == 127
        || (a == 100 && (64..128).contains(&b)) // shared address space
        || (a == 169 && b == 254)
        || (a == 172 && (16..32).contains(&b))
        || (a == 192 && b == 0 && c == 0) // protocol assignments
        || (a == 192 && b == 0 && c == 2) // documentation
        || (a == 192 && b == 88 && c == 99) // 6to4 relays
        || (a == 192 && b == 168)
        || (a == 198 && (18..20).contains(&b)) // benchmarking
        || (a == 198 && b == 51 && c == 100) // documentation
        || (a == 203 && b == 0 && c == 113) // documentation
        || a >= 224; // multicast, reserved and broadcast
    !special
}

/// The IPv4 address in an IPv4-mapped address (`::ffff:a.b.c.d`) or in
/// the NAT64 prefix (`64:ff9b::a.b.c.d`), which reach it.
fn embedded_v4(ip: Ipv6Addr) -> Option<Ipv4Addr> {
    if let Some(v4) = ip.to_ipv4_mapped() {
        return Some(v4);
    }
    let segments = ip.segments();
    (segments[..6] == [0x64, 0xff9b, 0, 0, 0, 0]).then(|| {
        let [.., high, low] = segments;
        Ipv4Addr::from((u32::from(high) << 16) | u32::from(low))
    })
}

/// Only global unicast (`2000::/3`) is public, except the special
/// purpose block `2001::/23` (Teredo, benchmarking, ORCHID and more),
/// documentation (`2001:db8::/32`, `3fff::/20`) and 6to4 (`2002::/16`);
/// Teredo and 6to4 may lead to private IPv4 addresses.
fn is_public_v6(ip: Ipv6Addr) -> bool {
    let [first, second, ..] = ip.segments();
    first & 0xe000 == 0x2000
        && !(first == 0x2001 && (second < 0x0200 || second == 0x0db8))
        && first != 0x2002
        && !(first == 0x3fff && second < 0x1000)
}

#[cfg(test)]
mod tests;
