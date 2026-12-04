//! Unit tests for names.

use super::*;

#[test]
fn trims_surrounding_whitespace() {
    assert_eq!(Name::parse("  Rome 2027 \n").unwrap().as_str(), "Rome 2027");
}

#[test]
fn rejects_empty_names() {
    assert_eq!(Name::parse(""), Err(NameError::Empty));
    assert_eq!(Name::parse(" \t "), Err(NameError::Empty));
}

#[test]
fn counts_characters_not_bytes() {
    let longest = "ä".repeat(MAX_NAME_CHARS);
    assert!(Name::parse(&longest).is_ok());
    assert_eq!(
        Name::parse(&format!("{longest}ä")),
        Err(NameError::TooLong {
            max: MAX_NAME_CHARS
        })
    );
}

#[test]
fn rejects_control_and_text_direction_characters() {
    for name in [
        "Bob\u{0}",
        "Bob\nAlice",
        "Bob\u{202E}ecilA",
        "\u{2066}Bob",
        "Bob\u{200F}",
    ] {
        assert_eq!(
            Name::parse(name),
            Err(NameError::InvisibleCharacters),
            "{name:?}"
        );
    }
}

#[test]
fn keeps_joiners_and_flag_tags() {
    let family = "Family \u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}";
    let persian = "\u{0645}\u{06CC}\u{200C}\u{062E}\u{0648}\u{0627}\u{0647}\u{0645}";
    let england = "\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}";
    for name in [family, persian, england] {
        assert_eq!(Name::parse(name).unwrap().as_str(), name);
    }
}

#[test]
fn composes_names_that_look_the_same() {
    let decomposed = Name::parse("Cafe\u{301}").unwrap();
    assert_eq!(decomposed, Name::parse("Caf\u{e9}").unwrap());
    assert_eq!(decomposed.as_str().chars().count(), 4);
}
