use super::*;

#[test]
fn ipv6_senders_count_by_their_64_network() {
    let network = |address: &str| network(address.parse().unwrap()).to_string();
    assert_eq!(network("2001:db8:1:2:aaaa::1"), "2001:db8:1:2::");
    assert_eq!(network("2001:db8:1:2:bbbb::9"), "2001:db8:1:2::");
    assert_eq!(network("203.0.113.7"), "203.0.113.7");
    assert_eq!(network("::ffff:203.0.113.7"), "203.0.113.7");
}
