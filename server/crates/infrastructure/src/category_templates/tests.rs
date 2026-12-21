//! Reading categories files.

use super::*;

#[test]
fn the_default_has_the_twelve_former_built_in_categories() {
    let templates = parse(DEFAULT).unwrap();
    let keys: Vec<&str> = templates.all().iter().map(|t| t.key.as_str()).collect();
    assert_eq!(keys.len(), 12);
    assert_eq!(keys[0], "groceries");
    let german = templates.for_locale("de");
    assert_eq!(german[0].1.as_str(), "Lebensmittel");
    assert_eq!(german[0].0.icon.as_ref().unwrap().as_str(), "basket");
}

#[test]
fn refuses_what_does_not_fit() {
    assert!(matches!(
        parse("{}"),
        Err(CategoryTemplatesError::Format(_))
    ));
    let icon = r#"{"categories": [{"key": "ski", "icon": "Ski", "names": {"en": "Ski"}}]}"#;
    assert!(matches!(
        parse(icon),
        Err(CategoryTemplatesError::Icon { .. })
    ));
    let name = r#"{"categories": [{"key": "ski", "names": {"en": " "}}]}"#;
    assert!(matches!(
        parse(name),
        Err(CategoryTemplatesError::Name { .. })
    ));
    let unknown = r#"{"categories": [], "extra": 1}"#;
    assert!(matches!(
        parse(unknown),
        Err(CategoryTemplatesError::Format(_))
    ));
    assert_eq!(parse(r#"{"categories": []}"#).unwrap().all().len(), 0);
}
