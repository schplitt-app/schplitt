use super::*;

fn public(address: &str) -> bool {
    is_public(address.parse().unwrap())
}

#[test]
fn public_addresses_pass() {
    for address in [
        "1.1.1.1",
        "93.184.215.14",
        "100.63.255.255",
        "100.128.0.1",
        "172.15.255.255",
        "172.32.0.1",
        "192.169.0.1",
        "223.255.255.255",
        "2606:4700:4700::1111",
        "2a01:4f8::1",
        "2001:200::1",
        "3fff:1000::1",
        "::ffff:8.8.8.8",
        "64:ff9b::808:808",
    ] {
        assert!(public(address), "{address}");
    }
}

#[test]
fn addresses_of_the_own_network_are_refused() {
    for address in [
        "0.0.0.0",
        "10.0.0.1",
        "100.64.0.1",
        "127.0.0.1",
        "169.254.169.254",
        "172.16.0.1",
        "172.31.255.255",
        "192.0.0.8",
        "192.0.2.1",
        "192.168.1.1",
        "198.18.0.1",
        "198.51.100.1",
        "203.0.113.1",
        "224.0.0.1",
        "240.0.0.1",
        "255.255.255.255",
        "::",
        "::1",
        "fc00::1",
        "fd12:3456::1",
        "fe80::1",
        "ff02::1",
        "2001:db8::1",
        "2001:2::1",
        "2001:10::1",
        "3fff::1",
        "192.88.99.1",
        "2001:0:4136:e378::1",
        "2002:c0a8:101::1",
        "::ffff:127.0.0.1",
        "::ffff:192.168.1.1",
        "64:ff9b::a00:1",
    ] {
        assert!(!public(address), "{address}");
    }
}

#[test]
fn ip_literals_must_be_public_unless_allowed() {
    let resolver = PublicResolver::new([
        "192.168.1.5".to_owned(),
        "[fd00::5]".to_owned(),
        " FD00:0::7 ".to_owned(),
        String::new(),
    ]);
    let allows = |url: &str| resolver.allows(&Url::parse(url).unwrap());
    assert!(allows("https://push.example/up"));
    assert!(allows("https://1.1.1.1/up"));
    assert!(!allows("https://127.0.0.1/up"));
    assert!(allows("https://192.168.1.5/up"));
    assert!(!allows("https://192.168.1.6/up"));
    assert!(allows("https://[fd00::5]/up"));
    assert!(!allows("https://[fd00::6]/up"));
    assert!(allows("https://[fd00::7]/up"));
}

#[tokio::test]
async fn names_resolve_only_to_public_addresses_unless_allowed() {
    let name = |host: &str| host.parse::<Name>().unwrap();
    let refused = PublicResolver::default().resolve(name("localhost")).await;
    assert!(refused.is_err());

    let allowed = PublicResolver::new([" LocalHost ".to_owned()])
        .resolve(name("localhost"))
        .await
        .unwrap();
    assert!(
        allowed
            .into_iter()
            .all(|address| address.ip().is_loopback())
    );
}
