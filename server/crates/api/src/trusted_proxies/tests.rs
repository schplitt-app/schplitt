//! Unit tests for the list of trusted proxies.

use super::*;

fn ip(address: &str) -> IpAddr {
    address.parse().unwrap()
}

#[test]
fn an_empty_list_trusts_any_peer() {
    for list in ["", " ", ","] {
        let proxies = TrustedProxies::parse(list).unwrap();
        assert_eq!(proxies, TrustedProxies::any());
        assert!(proxies.trusts(ip("203.0.113.9")));
    }
}

#[test]
fn trusts_listed_addresses_and_networks_only() {
    let proxies = TrustedProxies::parse("192.168.1.10, 172.16.0.0/12,fd00::/64").unwrap();
    for trusted in [
        "192.168.1.10",
        "172.18.0.1",
        "fd00::1",
        "::ffff:192.168.1.10",
    ] {
        assert!(proxies.trusts(ip(trusted)), "{trusted}");
    }
    for untrusted in ["192.168.1.11", "172.32.0.1", "fd00:0:0:1::1", "203.0.113.9"] {
        assert!(!proxies.trusts(ip(untrusted)), "{untrusted}");
    }
    assert_eq!(
        proxies.to_string(),
        "192.168.1.10/32, 172.16.0.0/12, fd00::/64"
    );
}

#[test]
fn a_zero_prefix_is_a_whole_family() {
    let proxies = TrustedProxies::parse("0.0.0.0/0").unwrap();
    assert!(proxies.trusts(ip("203.0.113.9")));
    assert!(!proxies.trusts(ip("2001:db8::1")));
}

#[test]
fn refuses_what_is_no_address() {
    for entry in [
        "proxy",
        "192.168.1.10/33",
        "fd00::/129",
        "10.0.0.0/x",
        "10.0.0.0/",
    ] {
        assert_eq!(
            TrustedProxies::parse(&format!("127.0.0.1,{entry}")),
            Err(InvalidProxy(entry.to_owned()))
        );
    }
}
