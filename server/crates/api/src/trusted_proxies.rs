//! The reverse proxies whose `X-Forwarded-For` the rate limits believe
//! (`TRUSTED_PROXIES`, ADR 0009).

use std::fmt;
use std::net::IpAddr;

/// Addresses and networks of trusted proxies, or any peer.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct TrustedProxies(Option<Vec<Network>>);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct Network {
    address: IpAddr,
    prefix: u8,
}

#[derive(Debug, thiserror::Error, PartialEq, Eq)]
#[error("{0:?} is no IP address or network such as 192.0.2.10 or 2001:db8::/64")]
pub struct InvalidProxy(String);

impl TrustedProxies {
    /// Every peer is a trusted proxy: right when only the proxy can reach
    /// the server, as with the port bound to 127.0.0.1.
    #[must_use]
    pub const fn any() -> Self {
        Self(None)
    }

    /// Parses a comma-separated list of addresses and networks in CIDR
    /// notation. An IPv4 address written as IPv6 (`::ffff:192.0.2.10`)
    /// counts as IPv4, but such a network must be written as IPv4. An
    /// empty list trusts any peer.
    ///
    /// # Errors
    ///
    /// [`InvalidProxy`] for the first entry that is neither.
    pub fn parse(list: &str) -> Result<Self, InvalidProxy> {
        let networks = list
            .split(',')
            .map(str::trim)
            .filter(|entry| !entry.is_empty())
            .map(Network::parse)
            .collect::<Result<Vec<_>, _>>()?;
        Ok(Self((!networks.is_empty()).then_some(networks)))
    }

    /// Whether a request from this peer may say whom it forwards.
    #[must_use]
    pub fn trusts(&self, peer: IpAddr) -> bool {
        self.0.as_ref().is_none_or(|networks| {
            networks
                .iter()
                .any(|network| network.contains(peer.to_canonical()))
        })
    }
}

impl fmt::Display for TrustedProxies {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match &self.0 {
            None => f.write_str("any peer"),
            Some(networks) => {
                for (n, network) in networks.iter().enumerate() {
                    if n > 0 {
                        f.write_str(", ")?;
                    }
                    write!(f, "{}/{}", network.address, network.prefix)?;
                }
                Ok(())
            }
        }
    }
}

impl Network {
    fn parse(entry: &str) -> Result<Self, InvalidProxy> {
        let invalid = || InvalidProxy(entry.to_owned());
        let (address, prefix) = match entry.split_once('/') {
            Some((address, prefix)) => (address, Some(prefix)),
            None => (entry, None),
        };
        let address: IpAddr = address
            .parse::<IpAddr>()
            .map_err(|_| invalid())?
            .to_canonical();
        let bits = if address.is_ipv4() { 32 } else { 128 };
        let prefix = match prefix {
            Some(prefix) => prefix.parse::<u8>().map_err(|_| invalid())?,
            None => bits,
        };
        if prefix > bits {
            return Err(invalid());
        }
        Ok(Self { address, prefix })
    }

    fn contains(&self, address: IpAddr) -> bool {
        match (self.address, address) {
            (IpAddr::V4(network), IpAddr::V4(address)) => {
                let mask = u32::MAX
                    .checked_shl(32 - u32::from(self.prefix))
                    .unwrap_or(0);
                network.to_bits() & mask == address.to_bits() & mask
            }
            (IpAddr::V6(network), IpAddr::V6(address)) => {
                let mask = u128::MAX
                    .checked_shl(128 - u32::from(self.prefix))
                    .unwrap_or(0);
                network.to_bits() & mask == address.to_bits() & mask
            }
            _ => false,
        }
    }
}

#[cfg(test)]
mod tests;
