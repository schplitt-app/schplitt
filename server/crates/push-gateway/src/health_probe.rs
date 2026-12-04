//! `schplitt-push-gateway healthcheck`: asks the running gateway's
//! `GET /healthz`, for container healthchecks in images without a shell
//! or curl.
//!
//! The server has the same probe; this crate depends on no other crate of
//! the workspace (ADR 0008).

use std::io::{self, BufRead, BufReader, Read, Write};
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr, TcpStream};
use std::time::Duration;

/// Connecting, sending and reading each give up after this long.
const TIMEOUT: Duration = Duration::from_secs(3);

/// The status line is read up to this many bytes, so a server that never
/// ends its line cannot make the probe read forever.
const MAX_STATUS_LINE: u64 = 256;

/// Where the probe connects: the address the gateway binds, with a wildcard
/// address replaced by loopback.
#[must_use]
pub fn probe_address(bind_addr: SocketAddr) -> SocketAddr {
    let ip = match bind_addr.ip() {
        IpAddr::V4(ip) if ip.is_unspecified() => IpAddr::V4(Ipv4Addr::LOCALHOST),
        IpAddr::V6(ip) if ip.is_unspecified() => IpAddr::V6(Ipv6Addr::LOCALHOST),
        ip => ip,
    };
    SocketAddr::new(ip, bind_addr.port())
}

/// `Ok` if the gateway bound to `bind_addr` answers `/healthz` with
/// status 200.
///
/// # Errors
///
/// If it cannot connect, the answer does not come in time, or its status
/// is another one.
pub fn check(bind_addr: SocketAddr) -> io::Result<()> {
    let mut stream = TcpStream::connect_timeout(&probe_address(bind_addr), TIMEOUT)?;
    stream.set_read_timeout(Some(TIMEOUT))?;
    stream.set_write_timeout(Some(TIMEOUT))?;
    // HTTP/1.0: the gateway closes the connection after its answer.
    stream.write_all(b"GET /healthz HTTP/1.0\r\nHost: localhost\r\n\r\n")?;
    let mut status_line = String::new();
    BufReader::new(stream.take(MAX_STATUS_LINE)).read_line(&mut status_line)?;
    let mut parts = status_line.split_whitespace();
    let version = parts.next().unwrap_or_default();
    if version.starts_with("HTTP/") && parts.next() == Some("200") {
        Ok(())
    } else {
        Err(io::Error::other(format!(
            "unexpected answer {:?}",
            status_line.trim_end()
        )))
    }
}

#[cfg(test)]
mod tests;
