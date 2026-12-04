use std::io::{Read, Write};
use std::net::{SocketAddr, TcpListener};
use std::thread;

use super::*;

/// A server on a free loopback port that answers one request with
/// `answer`, and its address.
fn serve_once(answer: &'static [u8]) -> SocketAddr {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let addr = listener.local_addr().unwrap();
    thread::spawn(move || {
        let (mut stream, _) = listener.accept().unwrap();
        let mut request = [0; 512];
        let _ = stream.read(&mut request).unwrap();
        stream.write_all(answer).unwrap();
    });
    addr
}

#[test]
fn wildcard_addresses_become_loopback() {
    assert_eq!(
        probe_address("0.0.0.0:8080".parse().unwrap()),
        "127.0.0.1:8080".parse().unwrap()
    );
    assert_eq!(
        probe_address("[::]:8080".parse().unwrap()),
        "[::1]:8080".parse().unwrap()
    );
}

#[test]
fn specific_addresses_stay() {
    let addr = "10.0.0.5:8080".parse().unwrap();
    assert_eq!(probe_address(addr), addr);
}

#[test]
fn status_200_is_healthy() {
    let addr = serve_once(b"HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nok");
    check(addr).unwrap();
}

#[test]
fn other_statuses_are_unhealthy() {
    let addr = serve_once(b"HTTP/1.1 503 Service Unavailable\r\n\r\n");
    let error = check(addr).unwrap_err();
    assert!(error.to_string().contains("503"), "{error}");
}

#[test]
fn answers_other_than_http_are_unhealthy() {
    let addr = serve_once(b"SSH-2.0-OpenSSH_10.0\r\n");
    assert!(check(addr).is_err());
}

#[test]
fn closing_without_an_answer_is_unhealthy() {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let addr = listener.local_addr().unwrap();
    thread::spawn(move || drop(listener.accept().unwrap()));
    assert!(check(addr).is_err());
}
