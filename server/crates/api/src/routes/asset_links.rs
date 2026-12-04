//! `GET /.well-known/assetlinks.json`: the Digital Asset Links statement
//! that lets Android open this server's invite links in the app (App
//! Links, ADR 0004). Android only trusts it for the domain the app names
//! in its manifest, so it matters for that server alone; others answer
//! 404.

use axum::Json;
use axum::extract::State;
use axum::response::{IntoResponse, Response};
use serde::Serialize;

use crate::problem_details::Problem;
use crate::state::AppState;

/// The Android app whose signing certificates this server vouches for.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AndroidApp {
    package: String,
    cert_fingerprints: Vec<String>,
}

#[derive(Debug, thiserror::Error, PartialEq, Eq)]
pub enum AndroidAppError {
    #[error("ANDROID_APP_PACKAGE is not an Android application ID: {0:?}")]
    Package(String),
    #[error(
        "ANDROID_APP_CERT_FINGERPRINTS must hold SHA-256 fingerprints like AB:CD:…, \
         32 bytes each, separated by commas; {0:?} is not one"
    )]
    Fingerprint(String),
}

impl AndroidApp {
    /// The app `package` signed with any of the certificates in
    /// `fingerprints`: SHA-256 fingerprints as `keytool` prints them,
    /// separated by commas. `None` if there are none, so the server
    /// vouches for no app.
    ///
    /// # Errors
    ///
    /// [`AndroidAppError`] if the package is no application ID or a
    /// fingerprint is not 32 bytes in hex separated by colons.
    pub fn new(package: &str, fingerprints: &str) -> Result<Option<Self>, AndroidAppError> {
        let cert_fingerprints = fingerprints
            .split(',')
            .map(str::trim)
            .filter(|fingerprint| !fingerprint.is_empty())
            .map(|fingerprint| {
                if is_fingerprint(fingerprint) {
                    Ok(fingerprint.to_ascii_uppercase())
                } else {
                    Err(AndroidAppError::Fingerprint(fingerprint.to_owned()))
                }
            })
            .collect::<Result<Vec<_>, _>>()?;
        if cert_fingerprints.is_empty() {
            return Ok(None);
        }
        if !is_application_id(package) {
            return Err(AndroidAppError::Package(package.to_owned()));
        }
        Ok(Some(Self {
            package: package.to_owned(),
            cert_fingerprints,
        }))
    }
}

/// `AB:CD:…` with 32 bytes.
fn is_fingerprint(text: &str) -> bool {
    let bytes: Vec<&str> = text.split(':').collect();
    bytes.len() == 32
        && bytes
            .iter()
            .all(|byte| byte.len() == 2 && byte.chars().all(|c| c.is_ascii_hexdigit()))
}

/// At least two segments separated by dots, each a letter followed by
/// letters, digits or underscores (Android's rule for application IDs).
fn is_application_id(text: &str) -> bool {
    let segments: Vec<&str> = text.split('.').collect();
    segments.len() >= 2
        && segments.iter().all(|segment| {
            let mut chars = segment.chars();
            chars.next().is_some_and(|c| c.is_ascii_alphabetic())
                && chars.all(|c| c.is_ascii_alphanumeric() || c == '_')
        })
}

#[derive(Serialize)]
struct Statement<'a> {
    relation: [&'static str; 1],
    target: Target<'a>,
}

#[derive(Serialize)]
struct Target<'a> {
    namespace: &'static str,
    package_name: &'a str,
    sha256_cert_fingerprints: &'a [String],
}

/// The statement list for the configured app, or 404 without one.
pub(crate) async fn get_asset_links(State(state): State<AppState>) -> Response {
    let Some(app) = &state.android_app else {
        return Problem::not_found().into_response();
    };
    Json([Statement {
        relation: ["delegate_permission/common.handle_all_urls"],
        target: Target {
            namespace: "android_app",
            package_name: &app.package,
            sha256_cert_fingerprints: &app.cert_fingerprints,
        },
    }])
    .into_response()
}

#[cfg(test)]
mod tests;
