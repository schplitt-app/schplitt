use axum::http::Request;

use super::*;

fn parts(forwarded: &[&str], peer: Option<&str>) -> Parts {
    let mut builder = Request::builder();
    for value in forwarded {
        builder = builder.header("x-forwarded-for", *value);
    }
    let mut request = builder.body(()).unwrap();
    if let Some(peer) = peer {
        request
            .extensions_mut()
            .insert(ConnectInfo(peer.parse::<SocketAddr>().unwrap()));
    }
    request.into_parts().0
}

#[test]
fn the_peer_counts_unless_a_proxy_forwards() {
    let parts = parts(&["198.51.100.1"], Some("203.0.113.9:4000"));
    assert_eq!(
        ClientAddress::Peer.of(&parts),
        Some("203.0.113.9".parse().unwrap())
    );
    assert_eq!(
        ClientAddress::ForwardedFor.of(&parts),
        Some("198.51.100.1".parse().unwrap())
    );
}

#[test]
fn the_proxy_appends_the_last_entry() {
    let parts = parts(&["1.1.1.1", "9.9.9.9, 198.51.100.2:443"], None);
    assert_eq!(
        ClientAddress::ForwardedFor.of(&parts),
        Some("198.51.100.2".parse().unwrap())
    );
    assert_eq!(ClientAddress::Peer.of(&parts), None);
}
