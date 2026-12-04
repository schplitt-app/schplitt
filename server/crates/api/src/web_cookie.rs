//! Cookies the server sets for the web app. All are httpOnly, so scripts in
//! the page cannot read them, and `SameSite=Lax`, so other sites cannot
//! send them along with their requests (except top-level navigations).
//! Parsing and formatting is the `cookie` crate's, through `axum-extra`.

use std::borrow::Cow;
use std::time::Duration;

use axum::http::HeaderMap;
use axum::http::header::COOKIE;
use axum_extra::extract::cookie::{Cookie, SameSite};
use percent_encoding::percent_decode_str;

/// One of our cookies: its name and the attributes it is always set with.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct WebCookie {
    name: String,
    /// Over HTTPS: only sent over HTTPS, and the `__Host-` prefix (in the
    /// name) stops subdomains from setting it.
    secure: bool,
}

impl WebCookie {
    pub(crate) fn new(name: String, secure: bool) -> Self {
        Self { name, secure }
    }

    /// The cookie's value from the request, if it has one, decoded as
    /// `CookieJar` encoded it. `CookieJar` is not used for reading:
    ///
    /// - Names are compared as sent. Browsers apply the `__Host-` rules to
    ///   the raw name, so a cookie named `%5F%5FHost-…`, which a sibling
    ///   subdomain may set, must not count as ours; `CookieJar` decodes
    ///   names.
    /// - With several cookies of this name, the first counts: browsers send
    ///   older ones first, so one that a sibling subdomain set later
    ///   (possible without the prefix) cannot take over. `CookieJar` keeps
    ///   the last one.
    pub(crate) fn read(&self, headers: &HeaderMap) -> Option<String> {
        let cookie = headers
            .get_all(COOKIE)
            .iter()
            .filter_map(|value| value.to_str().ok())
            .flat_map(Cookie::split_parse)
            .filter_map(Result::ok)
            .find(|cookie| cookie.name() == self.name)?;
        percent_decode_str(cookie.value())
            .decode_utf8()
            .ok()
            .map(Cow::into_owned)
            .filter(|value| !value.is_empty())
    }

    /// The cookie with `value`, for `CookieJar::add`. The jar
    /// percent-encodes characters a cookie cannot hold.
    pub(crate) fn with_value(
        &self,
        value: impl Into<String>,
        max_age: Duration,
    ) -> Cookie<'static> {
        let max_age =
            cookie::time::Duration::try_from(max_age).unwrap_or(cookie::time::Duration::MAX);
        Cookie::build((self.name.clone(), value.into()))
            .path("/")
            .max_age(max_age)
            .http_only(true)
            .same_site(SameSite::Lax)
            .secure(self.secure)
            .build()
    }

    /// The cookie for `CookieJar::remove`, which deletes it in the
    /// browser if the request carried it. Browsers only accept the deletion
    /// with the same attributes, which `__Host-` cookies require.
    pub(crate) fn removal(&self) -> Cookie<'static> {
        self.with_value("", Duration::ZERO)
    }
}

#[cfg(test)]
mod tests;
