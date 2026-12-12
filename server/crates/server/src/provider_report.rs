//! `schplitt check-idp`: prints what an identity provider offers that
//! Schplitt needs, and what only its settings can tell (ADR 0002).

use anyhow::bail;
use infrastructure::oidc::{Verdict, check_provider};

/// What the provider's settings must have, which nothing outside can see.
const BY_HAND: [&str; 5] = [
    "a confidential web client (OIDC_WEB_CLIENT_ID) with <PUBLIC_URL>/api/v1/auth/callback as redirect URI",
    "a public app client (OIDC_APP_CLIENT_ID) with PKCE and de.schepel.schplitt://oauth as redirect URI",
    "access tokens for the app as JWTs with PUBLIC_URL in aud: a fixed audience, or OIDC_RESOURCE_INDICATOR=on",
    "back-channel logout, if offered: <PUBLIC_URL>/api/v1/auth/backchannel-logout for the web client",
    "for AI apps (MCP=on): tokens with scope schplitt:agent carry <PUBLIC_URL>/mcp in aud (docs/self-hosting.md)",
];

/// Prints the findings; fails if the provider lacks something Schplitt
/// needs.
pub(crate) async fn print(issuer: &str) -> anyhow::Result<()> {
    let findings = check_provider(issuer)
        .await
        .map_err(|reason| anyhow::anyhow!(reason))?;
    println!("Identity provider {issuer}\n");
    for finding in &findings {
        let mark = match finding.verdict {
            Verdict::Fine => "ok  ",
            Verdict::Optional => "note",
            Verdict::Missing => "FAIL",
        };
        println!("  {mark}  {}", finding.text);
    }
    println!("\nCheck by hand in the provider's settings:");
    for item in BY_HAND {
        println!("  -  {item}");
    }
    let failed = findings
        .iter()
        .filter(|finding| finding.verdict == Verdict::Missing)
        .count();
    if failed > 0 {
        bail!("the provider lacks {failed} thing(s) Schplitt needs");
    }
    Ok(())
}
