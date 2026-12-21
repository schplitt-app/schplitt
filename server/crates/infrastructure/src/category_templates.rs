//! The categories new groups start with (ADR 0005): the built-in default,
//! or a JSON file of the same form the host names in `CATEGORIES_FILE`.

use std::collections::BTreeMap;

use domain::{CategoryIcon, CategoryName, CategoryTemplate, CategoryTemplates};
use serde::Deserialize;

/// The default, the twelve categories servers before 0.1.0-rc.15 had
/// built in, in German and English.
pub const DEFAULT: &str = include_str!("category_templates/default.json");

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct File {
    #[serde(rename = "$comment", default)]
    _comment: Option<String>,
    categories: Vec<Entry>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Entry {
    key: String,
    #[serde(default)]
    icon: Option<String>,
    names: BTreeMap<String, String>,
}

#[derive(Debug, thiserror::Error)]
pub enum CategoryTemplatesError {
    #[error("not a categories file: {0}")]
    Format(#[from] serde_json::Error),
    #[error("the category {key:?} has an invalid icon {icon:?}")]
    Icon { key: String, icon: String },
    #[error("the category {key:?} has an invalid name in {language:?}")]
    Name { key: String, language: String },
    #[error(transparent)]
    Templates(#[from] domain::CategoryTemplateError),
}

/// Reads a categories file.
///
/// # Errors
///
/// [`CategoryTemplatesError`] if the JSON does not have the form, or an
/// icon, name or key is invalid.
pub fn parse(json: &str) -> Result<CategoryTemplates, CategoryTemplatesError> {
    let file: File = serde_json::from_str(json)?;
    let templates = file
        .categories
        .into_iter()
        .map(|entry| {
            let icon = entry
                .icon
                .map(|icon| {
                    CategoryIcon::parse(&icon).map_err(|_| CategoryTemplatesError::Icon {
                        key: entry.key.clone(),
                        icon,
                    })
                })
                .transpose()?;
            let names = entry
                .names
                .into_iter()
                .map(|(language, name)| {
                    let parsed =
                        CategoryName::parse(&name).map_err(|_| CategoryTemplatesError::Name {
                            key: entry.key.clone(),
                            language: language.clone(),
                        })?;
                    Ok((language, parsed))
                })
                .collect::<Result<Vec<_>, CategoryTemplatesError>>()?;
            Ok(CategoryTemplate {
                key: entry.key,
                icon,
                names,
            })
        })
        .collect::<Result<Vec<_>, CategoryTemplatesError>>()?;
    Ok(CategoryTemplates::new(templates)?)
}

#[cfg(test)]
mod tests;
