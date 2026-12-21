//! Unit tests for categories.

use super::*;

#[test]
fn category_names_have_at_most_fifty_characters() {
    let longest = "ä".repeat(MAX_CATEGORY_NAME_CHARS);
    assert_eq!(CategoryName::parse(&longest).unwrap().as_str(), longest);
    assert_eq!(
        CategoryName::parse(&format!("{longest}ä")),
        Err(NameError::TooLong {
            max: MAX_CATEGORY_NAME_CHARS
        })
    );
}

#[test]
fn category_names_follow_the_rules_of_names() {
    assert_eq!(
        CategoryName::parse("  Ski pass ").unwrap().as_str(),
        "Ski pass"
    );
    assert_eq!(CategoryName::parse(" "), Err(NameError::Empty));
    assert_eq!(
        CategoryName::parse("Ski\u{202E}pass"),
        Err(NameError::InvisibleCharacters)
    );
}

#[test]
fn tells_built_in_categories_apart() {
    let category = |kind| Category {
        id: CategoryId::from_uuid(Uuid::from_u128(1)),
        kind,
        created_by: None,
        version: 1,
    };
    let groceries = category(CategoryKind::BuiltIn {
        key: "groceries".to_owned(),
    });
    let ski_pass = category(CategoryKind::Custom {
        name: CategoryName::parse("Ski pass").unwrap(),
        icon: None,
    });
    assert!(groceries.is_built_in());
    assert!(!ski_pass.is_built_in());
}

#[test]
fn icons_are_keys() {
    for key in ["fuel", "a", "ski_2", &"x".repeat(30)] {
        assert_eq!(CategoryIcon::parse(key).unwrap().as_str(), key);
    }
    for key in [
        "",
        "Fuel",
        "2ski",
        "_ski",
        "ski-pass",
        "ski pass",
        &"x".repeat(31),
    ] {
        assert_eq!(CategoryIcon::parse(key), Err(CategoryIconError));
    }
}
