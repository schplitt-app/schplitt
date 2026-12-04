//! Where the address of a server without a key comes from, which its
//! limit is counted by.

use std::net::{IpAddr, SocketAddr};

use axum::extract::ConnectInfo;
use axum::http::request::Parts;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClientAddress {
    /// The peer of the connection: servers reach the gateway directly.
    Peer,
    /// The last entry of `X-Forwarded-For`, which a reverse proxy such as
    /// Caddy appends. Only behind such a proxy, or anyone picks their
    /// address.
    ForwardedFor,
}

impl ClientAddress {
    /// The address, if the connection or the header gives one.
    #[must_use]
    pub fn of(self, parts: &Parts) -> Option<IpAddr> {
        let peer = || {
            parts
                .extensions
                .get::<ConnectInfo<SocketAddr>>()
                .map(|ConnectInfo(address)| address.ip())
        };
        match self {
            Self::Peer => peer(),
            Self::ForwardedFor => last_forwarded_for(parts),
        }
    }
}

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

#[cfg(test)]
mod tests;
