//! The Content Security Policy of the web app's pages (ADR 0009).
//!
//! The SPA's `index.html` carries two inline scripts: the theme script
//! from `app.html` and the start script that the web build writes, whose
//! text changes with every build. The policy allows exactly these by their SHA-256 hashes,
//! read from the built file when the server starts, and nothing else
//! inline. Styles may be inline: Svelte and Bits UI set `style`
//! attributes, and a style cannot run code.

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use sha2::{Digest, Sha256};
use url::Url;

/// The policy for the pages in `index_html`; sign-out forms may lead to
/// the identity provider at `issuer`.
#[must_use]
pub fn web_app_policy(index_html: &str, issuer: &str) -> String {
    let mut scripts = vec!["'self'".to_owned()];
    scripts.extend(
        inline_scripts(index_html)
            .map(|script| format!("'sha256-{}'", STANDARD.encode(Sha256::digest(script)))),
    );
    // Signing out posts a form to the server, which redirects to the
    // provider; browsers check form-action along the redirects.
    let mut forms = "'self'".to_owned();
    if let Some(origin) = Url::parse(issuer)
        .ok()
        .map(|url| url.origin())
        .filter(url::Origin::is_tuple)
    {
        forms.push(' ');
        forms.push_str(&origin.ascii_serialization());
    }
    [
        "default-src 'self'".to_owned(),
        format!("script-src {}", scripts.join(" ")),
        "style-src 'self' 'unsafe-inline'".to_owned(),
        // Vite inlines small images as data: URLs; receipt previews and
        // exports are blob: URLs.
        "img-src 'self' data: blob:".to_owned(),
        "object-src 'none'".to_owned(),
        "base-uri 'none'".to_owned(),
        format!("form-action {forms}"),
        "frame-ancestors 'none'".to_owned(),
    ]
    .join("; ")
}

/// The text of every `<script>` without `src`, exactly as the browser
/// hashes it.
fn inline_scripts(html: &str) -> impl Iterator<Item = &str> {
    let lower = html.to_ascii_lowercase();
    let mut found = Vec::new();
    let mut rest = 0;
    while let Some(start) = lower[rest..].find("<script").map(|at| rest + at) {
        let Some(tag_end) = lower[start..].find('>').map(|at| start + at + 1) else {
            break;
        };
        let Some(end) = lower[tag_end..].find("</script").map(|at| tag_end + at) else {
            break;
        };
        if !lower[start..tag_end].contains(" src=") {
            found.push(&html[tag_end..end]);
        }
        rest = end;
    }
    found.into_iter()
}

#[cfg(test)]
mod tests;
