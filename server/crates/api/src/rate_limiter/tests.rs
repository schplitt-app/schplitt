use axum::http::Request;

use super::*;
use crate::trusted_proxies::TrustedProxies;

fn parts(peer: Option<&str>, forwarded_for: &[&str]) -> Parts {
    let mut request = Request::builder();
    for value in forwarded_for {
        request = request.header("x-forwarded-for", *value);
    }
    let (mut parts, ()) = request.body(()).unwrap().into_parts();
    if let Some(peer) = peer {
        parts
            .extensions
            .insert(ConnectInfo::<SocketAddr>(peer.parse().unwrap()));
    }
    parts
}

fn ip(address: &str) -> IpAddr {
    address.parse().unwrap()
}

fn limiter(address: ClientAddress) -> RateLimiter {
    RateLimiter::new(Quota::per_hour(NonZeroU32::new(2).unwrap()), address)
}

#[test]
fn uses_the_peer_unless_told_to_trust_the_proxy() {
    let request = parts(Some("192.0.2.1:4000"), &["198.51.100.7"]);
    assert_eq!(
        limiter(ClientAddress::Peer).client_address(&request),
        ip("192.0.2.1")
    );
    assert_eq!(
        limiter(ClientAddress::ForwardedFor(TrustedProxies::any())).client_address(&request),
        ip("198.51.100.7")
    );
}

#[test]
fn trusts_only_the_address_the_proxy_added() {
    // The client sent "203.0.113.9" itself; the proxy appended the rest.
    let request = parts(
        Some("127.0.0.1:4000"),
        &["203.0.113.9", "10.0.0.1, 198.51.100.7"],
    );
    assert_eq!(
        limiter(ClientAddress::ForwardedFor(TrustedProxies::any())).client_address(&request),
        ip("198.51.100.7")
    );
}

#[test]
fn reads_addresses_with_ports() {
    let limiter = limiter(ClientAddress::ForwardedFor(TrustedProxies::any()));
    for (header, expected) in [
        ("198.51.100.7:80", "198.51.100.7"),
        ("[2001:db8::1]:443", "2001:db8::1"),
    ] {
        let request = parts(Some("127.0.0.1:4000"), &[header]);
        assert_eq!(limiter.client_address(&request), ip(expected));
    }
}

#[test]
fn falls_back_to_the_peer_without_a_usable_header() {
    let peer = Some("192.0.2.1:4000");
    for headers in [&[][..], &["unknown"], &["198.51.100.7, "]] {
        assert_eq!(
            limiter(ClientAddress::ForwardedFor(TrustedProxies::any()))
                .client_address(&parts(peer, headers)),
            ip("192.0.2.1"),
        );
    }
    assert_eq!(
        limiter(ClientAddress::Peer).client_address(&parts(None, &[])),
        ip("0.0.0.0")
    );
}

#[test]
fn ipv6_clients_share_a_limit_per_64_network() {
    assert_eq!(
        client_key(ip("2001:db8:1:2:aaaa:bbbb:cccc:dddd")),
        ip("2001:db8:1:2::")
    );
    assert_eq!(client_key(ip("::ffff:192.0.2.1")), ip("192.0.2.1"));
    assert_eq!(client_key(ip("192.0.2.1")), ip("192.0.2.1"));
}

#[test]
fn refuses_requests_over_the_limit() {
    let limiter = limiter(ClientAddress::Peer);
    let alice = parts(Some("192.0.2.1:4000"), &[]);
    let alice_again = parts(Some("192.0.2.1:5000"), &[]);
    let bob = parts(Some("192.0.2.2:4000"), &[]);
    assert!(limiter.check(&alice).is_ok());
    assert!(limiter.check(&alice_again).is_ok());
    let wait = limiter.check(&alice).unwrap_err();
    assert!(wait > Duration::from_mins(29), "{wait:?}");
    assert!(limiter.check(&bob).is_ok());
}

#[test]
fn believes_the_header_only_from_trusted_proxies() {
    let proxies = TrustedProxies::parse("192.168.1.10").unwrap();
    let limiter = limiter(ClientAddress::ForwardedFor(proxies));
    assert_eq!(
        limiter.client_address(&parts(Some("192.168.1.10:4000"), &["198.51.100.7"])),
        ip("198.51.100.7")
    );
    // Someone in the LAN past the proxy, claiming another address.
    assert_eq!(
        limiter.client_address(&parts(Some("192.168.1.66:4000"), &["198.51.100.7"])),
        ip("192.168.1.66")
    );
}
