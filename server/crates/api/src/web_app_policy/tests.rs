use super::{inline_scripts, web_app_policy};

const HTML: &str = "<!doctype html><html><head>\
    <script>alert(1)</script>\
    <SCRIPT type=\"module\" src=\"/_app/start.js\"></SCRIPT>\
    </head><body><div style=\"display: contents\">\
    <script>\n{ start() }\n</script></div></body></html>";

#[test]
fn allows_the_inline_scripts_by_hash() {
    let policy = web_app_policy(HTML, "https://auth.example/realms/schplitt");
    // printf 'alert(1)' | openssl dgst -sha256 -binary | base64
    assert!(policy.contains("'sha256-bhHHL3z2vDgxUt0W3dWQOrprscmda2Y5pLsLg4GF+pI='"));
    assert_eq!(policy.matches("'sha256-").count(), 2);
    assert!(!policy.contains("unsafe-eval"));
    assert!(!policy.contains("script-src 'self' 'unsafe-inline'"));
}

#[test]
fn lets_sign_out_reach_the_provider() {
    let policy = web_app_policy(HTML, "https://auth.example:8443/realms/schplitt");
    assert!(policy.contains("form-action 'self' https://auth.example:8443;"));
    let policy = web_app_policy("", "not a url");
    assert!(policy.contains("form-action 'self';"));
    assert_eq!(
        policy,
        "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; \
         img-src 'self' data: blob:; object-src 'none'; base-uri 'none'; \
         form-action 'self'; frame-ancestors 'none'"
    );
}

#[test]
fn stops_at_an_unclosed_script() {
    assert_eq!(inline_scripts("<script>x").count(), 0);
    assert_eq!(inline_scripts("<script").count(), 0);
}
