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

fn template(key: &str, names: &[(&str, &str)]) -> CategoryTemplate {
    CategoryTemplate {
        key: key.to_owned(),
        icon: None,
        names: names
            .iter()
            .map(|(code, name)| ((*code).to_owned(), CategoryName::parse(name).unwrap()))
            .collect(),
    }
}

#[test]
fn templates_come_in_the_creators_language_else_english_else_the_first() {
    let templates = CategoryTemplates::new(vec![
        template("groceries", &[("de", "Lebensmittel"), ("en", "Groceries")]),
        template("rent", &[("en", "Rent")]),
        template("fika", &[("sv", "Fika")]),
    ])
    .unwrap();
    let names = |locale| {
        templates
            .for_locale(locale)
            .into_iter()
            .map(|(_, name)| name.into_string())
            .collect::<Vec<_>>()
    };
    assert_eq!(names("de-AT"), ["Lebensmittel", "Rent", "Fika"]);
    assert_eq!(names("fr"), ["Groceries", "Rent", "Fika"]);
}

#[test]
fn templates_need_distinct_keys_and_a_name() {
    let invalid = CategoryTemplates::new(vec![template("Rent", &[("en", "Rent")])]);
    assert_eq!(
        invalid,
        Err(CategoryTemplateError::InvalidKey("Rent".into()))
    );
    let twice = CategoryTemplates::new(vec![
        template("rent", &[("en", "Rent")]),
        template("rent", &[("en", "Flat")]),
    ]);
    assert_eq!(
        twice,
        Err(CategoryTemplateError::DuplicateKey("rent".into()))
    );
    let nameless = CategoryTemplates::new(vec![template("rent", &[])]);
    assert_eq!(nameless, Err(CategoryTemplateError::NoName("rent".into())));
    // The same name twice in a language: the second is left out.
    let same = CategoryTemplates::new(vec![
        template("rent", &[("en", "Rent")]),
        template("lease", &[("en", "rent")]),
    ])
    .unwrap();
    assert_eq!(same.for_locale("en").len(), 1);
}
