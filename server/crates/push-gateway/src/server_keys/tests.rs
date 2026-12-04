use super::*;

#[test]
fn a_new_key_is_found_by_its_line() {
    let (key, line) = new_key("schplitt-home").unwrap();
    assert_eq!(key.len(), 43);
    let keys = ServerKeys::parse(&format!("# servers\n\n  {line}  \n")).unwrap();
    assert_eq!(keys.len(), 1);
    assert_eq!(keys.identify(&key), Some("schplitt-home"));
    assert_eq!(keys.identify("guess"), None);
}

#[test]
fn hashes_may_be_upper_case() {
    let (key, line) = new_key("a").unwrap();
    let keys = ServerKeys::parse(&line.to_uppercase().replacen('A', "a", 1)).unwrap();
    assert_eq!(keys.identify(&key), Some("a"));
}

#[test]
fn lines_that_do_not_fit_are_refused() {
    let hash = "0".repeat(64);
    for (text, error) in [
        ("lonely".to_owned(), KeysFileError::Line(1)),
        (format!("a {hash} extra"), KeysFileError::Line(1)),
        (
            format!("# ok\na {}", "0".repeat(63)),
            KeysFileError::Line(2),
        ),
        (format!("a {}", "g".repeat(64)), KeysFileError::Line(1)),
        (format!("bad/name {hash}"), KeysFileError::Line(1)),
        (format!("a {hash}\nb {hash}"), KeysFileError::Duplicate(2)),
        (
            format!("a {hash}\na {}", "1".repeat(64)),
            KeysFileError::Duplicate(2),
        ),
    ] {
        assert_eq!(ServerKeys::parse(&text).unwrap_err(), error, "{text}");
    }
}

#[test]
fn server_names_are_short_and_plain() {
    assert!(new_key("").is_err());
    assert!(new_key("with space").is_err());
    assert!(new_key(&"a".repeat(65)).is_err());
    assert!(new_key("Home.server_1-a").is_ok());
}
