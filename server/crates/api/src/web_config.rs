//! Where the web app is served, and what follows from it: the origin that
//! requests with the session cookie must come from, and the cookies.

use axum::http::HeaderMap;
use axum::http::header::ORIGIN;
use url::{Host, Url};

use crate::web_cookie::WebCookie;

/// Longest sign-in state accepted in a cookie name; ours have 22 characters.
const MAX_STATE_LEN: usize = 64;

#[derive(Debug, thiserror::Error)]
#[error("PUBLIC_URL must be an absolute http(s) URL without a path, got {0:?}")]
pub struct WebConfigError(String);

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WebConfig {
    /// `https://schplitt.example.com`, without a trailing slash; what
    /// browsers send as `Origin`.
    origin: String,
    https: bool,
    /// The host is this machine: `localhost`, a `*.localhost` name or a
    /// loopback address.
    local: bool,
}

impl WebConfig {
    /// # Errors
    ///
    /// [`WebConfigError`] unless `public_url` is an absolute http(s) URL
    /// without path, query or credentials: the web app is served at `/`.
    pub fn new(public_url: &str) -> Result<Self, WebConfigError> {
        let invalid = || WebConfigError(public_url.to_owned());
        let url = Url::parse(public_url).map_err(|_| invalid())?;
        let plain = url.path() == "/"
            && url.query().is_none()
            && url.fragment().is_none()
            && url.username().is_empty()
            && url.password().is_none();
        if !matches!(url.scheme(), "http" | "https") || !url.has_host() || !plain {
            return Err(invalid());
        }
        let local = match url.host() {
            Some(Host::Domain(name)) => name == "localhost" || name.ends_with(".localhost"),
            Some(Host::Ipv4(address)) => address.is_loopback(),
            Some(Host::Ipv6(address)) => address.is_loopback(),
            None => false,
        };
        Ok(Self {
            origin: url.origin().ascii_serialization(),
            https: url.scheme() == "https",
            local,
        })
    }

    /// Whether the web app is reached over plain http from other machines:
    /// session cookies and sign-ins then cross the network unencrypted.
    /// Fine only on this machine.
    #[must_use]
    pub fn is_plain_http_remotely(&self) -> bool {
        !self.https && !self.local
    }

    /// `https://schplitt.example.com`, without a trailing slash.
    #[must_use]
    pub fn origin(&self) -> &str {
        &self.origin
    }

    /// An absolute URL of the web app, e.g. `url("/")`.
    #[must_use]
    pub fn url(&self, path: &str) -> String {
        format!("{}{path}", self.origin)
    }

    /// Whether the request comes from the web app's own pages. Browsers send
    /// `Origin` with every POST, PUT, PATCH and DELETE; `Sec-Fetch-Site`
    /// covers browsers that leave it out. A request with neither is refused.
    pub(crate) fn is_same_origin(&self, headers: &HeaderMap) -> bool {
        match headers.get(ORIGIN) {
            Some(origin) => origin == self.origin.as_str(),
            None => headers
                .get("sec-fetch-site")
                .is_some_and(|site| site == "same-origin"),
        }
    }

    pub(crate) fn session_cookie(&self) -> WebCookie {
        self.cookie("schplitt_session")
    }

    /// Holds one sign-in attempt between the redirect to the provider and
    /// its callback. It is named after the attempt's state, so attempts in
    /// several tabs do not overwrite each other. `None` unless the state is
    /// URL-safe base64, as this server creates it.
    pub(crate) fn login_cookie(&self, state: &str) -> Option<WebCookie> {
        let url_safe = |b: u8| b.is_ascii_alphanumeric() || b == b'-' || b == b'_';
        (!state.is_empty() && state.len() <= MAX_STATE_LEN && state.bytes().all(url_safe))
            .then(|| self.cookie(&format!("schplitt_login_{state}")))
    }

    /// Over HTTPS the `__Host-` prefix stops subdomains from setting the
    /// cookie, which also needs `Secure`.
    fn cookie(&self, name: &str) -> WebCookie {
        if self.https {
            WebCookie::new(format!("__Host-{name}"), true)
        } else {
            WebCookie::new(name.to_owned(), false)
        }
    }
}

#[cfg(test)]
mod tests;
