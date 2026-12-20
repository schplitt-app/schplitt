//! The web app's sign-in, session cookie and sign-out through the router,
//! with fake ports (ADR 0002).

mod support;

use std::sync::atomic::Ordering;

use api::extractors::CurrentUser;
use api::origin_check::require_same_origin;
use axum::Router;
use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use axum::middleware::from_fn_with_state;
use axum::routing::get;
use support::{Fakes, PUBLIC_URL, header_of, json_body, set_cookies};
use tower::ServiceExt;

/// The login cookie of the fake provider's attempt, whose state is `s1`.
const LOGIN_COOKIE: &str = "__Host-schplitt_login_s1";
const SESSION_COOKIE: &str = "__Host-schplitt_session";

fn get_with_cookie(path: &str, cookie: Option<&str>) -> Request<Body> {
    let mut request = Request::get(path);
    if let Some(cookie) = cookie {
        request = request.header(header::COOKIE, cookie);
    }
    request.body(Body::empty()).unwrap()
}

fn logout(cookie: Option<&str>, origin: Option<&str>) -> Request<Body> {
    let mut request = Request::post("/api/v1/auth/logout");
    if let Some(cookie) = cookie {
        request = request.header(header::COOKIE, cookie);
    }
    if let Some(origin) = origin {
        request = request.header(header::ORIGIN, origin);
    }
    request.body(Body::empty()).unwrap()
}

#[tokio::test]
async fn login_sends_the_browser_to_the_provider_and_remembers_the_attempt() {
    let fakes = Fakes::new();
    let response = fakes
        .send(get_with_cookie(
            "/api/v1/auth/login?return_to=%2Fgroups%2F7",
            None,
        ))
        .await;
    assert_eq!(response.status(), StatusCode::SEE_OTHER);
    assert_eq!(
        header_of(&response, header::LOCATION),
        "https://auth.example/auth?state=s1"
    );
    assert_eq!(header_of(&response, header::CACHE_CONTROL), "no-store");
    assert_eq!(
        set_cookies(&response),
        [format!(
            "{LOGIN_COOKIE}=n1.v1./groups/7; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=600"
        )]
    );
}

#[tokio::test]
async fn login_returns_only_to_paths_of_the_web_app() {
    let fakes = Fakes::new();
    for return_to in ["%2F%2Fevil.example", "https%3A%2F%2Fevil.example", "groups"] {
        let response = fakes
            .send(get_with_cookie(
                &format!("/api/v1/auth/login?return_to={return_to}"),
                None,
            ))
            .await;
        assert!(
            set_cookies(&response)[0].starts_with(&format!("{LOGIN_COOKIE}=n1.v1./;")),
            "{return_to}"
        );
    }
}

#[tokio::test]
async fn login_reports_an_unavailable_provider() {
    let fakes = Fakes::new();
    fakes.provider.down.store(true, Ordering::SeqCst);
    let response = fakes
        .send(get_with_cookie("/api/v1/auth/login", None))
        .await;
    assert_eq!(response.status(), StatusCode::SEE_OTHER);
    assert_eq!(
        header_of(&response, header::LOCATION),
        "/?login_error=unavailable"
    );
    assert_eq!(set_cookies(&response), Vec::<&str>::new());
}

#[tokio::test]
async fn callback_starts_a_session_and_returns_to_the_page() {
    let fakes = Fakes::new();
    let response = fakes
        .send(get_with_cookie(
            "/api/v1/auth/callback?code=good&state=s1",
            Some(&format!("{LOGIN_COOKIE}=n1.v1./groups/7")),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::SEE_OTHER);
    assert_eq!(header_of(&response, header::LOCATION), "/groups/7");
    assert_eq!(
        set_cookies(&response),
        [
            format!("{LOGIN_COOKIE}=; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=0"),
            format!(
                "{SESSION_COOKIE}=session-1; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=2592000"
            ),
        ]
    );

    let me = fakes
        .send(get_with_cookie(
            "/api/v1/me",
            Some(&format!("theme=dark; {SESSION_COOKIE}=session-1")),
        ))
        .await;
    assert_eq!(me.status(), StatusCode::OK);
    assert_eq!(json_body(me).await["displayName"], "Alice");
}

#[tokio::test]
async fn attempts_in_several_tabs_do_not_overwrite_each_other() {
    let fakes = Fakes::new();
    let response = fakes
        .send(get_with_cookie(
            "/api/v1/auth/callback?code=good&state=s1",
            Some(&format!(
                "__Host-schplitt_login_s2=n2.v2./; {LOGIN_COOKIE}=n1.v1./groups/7"
            )),
        ))
        .await;
    assert_eq!(header_of(&response, header::LOCATION), "/groups/7");
    let cleared: Vec<_> = set_cookies(&response)
        .into_iter()
        .filter(|cookie| cookie.contains("Max-Age=0"))
        .collect();
    assert_eq!(cleared.len(), 1);
    assert!(cleared[0].starts_with(&format!("{LOGIN_COOKIE}=;")));
}

#[tokio::test]
async fn callback_ends_the_session_the_browser_had_before() {
    let fakes = Fakes::new();
    let previous = fakes.sessions.sign_in_alice().await;
    fakes
        .send(get_with_cookie(
            "/api/v1/auth/callback?code=good&state=s1",
            Some(&format!(
                "{LOGIN_COOKIE}=n1.v1./; {SESSION_COOKIE}={previous}"
            )),
        ))
        .await;
    let sessions = fakes.sessions.by_token.lock().unwrap();
    assert!(!sessions.contains_key(&previous));
    assert_eq!(sessions.len(), 1);
}

#[tokio::test]
async fn callback_refuses_attempts_this_browser_did_not_start() {
    let fakes = Fakes::new();
    let attempt = format!("{LOGIN_COOKIE}=n1.v1./");
    for (path, cookie) in [
        ("/api/v1/auth/callback?code=good&state=s1", None),
        (
            "/api/v1/auth/callback?code=good&state=s2",
            Some(attempt.as_str()),
        ),
        ("/api/v1/auth/callback?code=good", Some(attempt.as_str())),
        (
            "/api/v1/auth/callback?code=forged&state=s1",
            Some(attempt.as_str()),
        ),
        (
            "/api/v1/auth/callback?code=good&state=s1",
            Some("__Host-schplitt_login_s1=garbage"),
        ),
    ] {
        let response = fakes.send(get_with_cookie(path, cookie)).await;
        assert_eq!(response.status(), StatusCode::SEE_OTHER);
        assert_eq!(
            header_of(&response, header::LOCATION),
            "/?login_error=failed",
            "{path} {cookie:?}"
        );
        assert!(set_cookies(&response).iter().all(|cookie| {
            cookie.starts_with("__Host-schplitt_login_") && cookie.contains("Max-Age=0")
        }));
    }
    assert!(fakes.sessions.by_token.lock().unwrap().is_empty());
}

#[tokio::test]
async fn callback_tells_cancelled_failed_and_unavailable_apart() {
    let fakes = Fakes::new();
    let attempt = format!("{LOGIN_COOKIE}=n1.v1./");
    for (query, reason) in [
        ("error=access_denied&state=s1", "cancelled"),
        ("error=server_error&state=s1", "failed"),
        ("code=down&state=s1", "unavailable"),
    ] {
        let response = fakes
            .send(get_with_cookie(
                &format!("/api/v1/auth/callback?{query}"),
                Some(&attempt),
            ))
            .await;
        assert_eq!(
            header_of(&response, header::LOCATION),
            format!("/?login_error={reason}")
        );
    }
}

#[tokio::test]
async fn an_unknown_session_asks_to_sign_in() {
    let response = Fakes::new()
        .send(get_with_cookie(
            "/api/v1/me",
            Some(&format!("{SESSION_COOKIE}=session-guessed")),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn logout_ends_the_session_and_signs_out_at_the_provider() {
    let fakes = Fakes::new();
    let token = fakes.sessions.sign_in_alice().await;
    let response = fakes
        .send(logout(
            Some(&format!("{SESSION_COOKIE}={token}")),
            Some(PUBLIC_URL),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::SEE_OTHER);
    assert_eq!(
        header_of(&response, header::LOCATION),
        "https://auth.example/logout?id_token_hint=id-token-of-alice"
    );
    assert_eq!(
        set_cookies(&response),
        [format!(
            "{SESSION_COOKIE}=; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=0"
        )]
    );
    assert!(fakes.sessions.by_token.lock().unwrap().is_empty());
}

#[tokio::test]
async fn logout_ends_the_session_even_if_the_provider_is_down() {
    let fakes = Fakes::new();
    let token = fakes.sessions.sign_in_alice().await;
    fakes.provider.down.store(true, Ordering::SeqCst);
    let response = fakes
        .send(logout(
            Some(&format!("{SESSION_COOKIE}={token}")),
            Some(PUBLIC_URL),
        ))
        .await;
    assert_eq!(header_of(&response, header::LOCATION), "/");
    assert!(fakes.sessions.by_token.lock().unwrap().is_empty());
}

#[tokio::test]
async fn logout_keeps_the_cookie_if_the_session_cannot_be_ended() {
    let fakes = Fakes::new();
    let token = fakes.sessions.sign_in_alice().await;
    fakes.sessions.broken.store(true, Ordering::SeqCst);
    let response = fakes
        .send(logout(
            Some(&format!("{SESSION_COOKIE}={token}")),
            Some(PUBLIC_URL),
        ))
        .await;
    assert_eq!(response.status(), StatusCode::INTERNAL_SERVER_ERROR);
    assert_eq!(set_cookies(&response), Vec::<&str>::new());
}

#[tokio::test]
async fn logout_refuses_requests_from_other_sites() {
    let fakes = Fakes::new();
    let token = fakes.sessions.sign_in_alice().await;
    let cookie = format!("{SESSION_COOKIE}={token}");
    for origin in [Some("https://evil.example"), Some("null"), None] {
        let response = fakes.send(logout(Some(&cookie), origin)).await;
        assert_eq!(response.status(), StatusCode::FORBIDDEN, "{origin:?}");
        assert_eq!(
            header_of(&response, header::CONTENT_TYPE),
            "application/problem+json"
        );
    }
    assert!(fakes.sessions.by_token.lock().unwrap().contains_key(&token));
}

#[tokio::test]
async fn logout_without_a_session_goes_home() {
    let response = Fakes::new().send(logout(None, Some(PUBLIC_URL))).await;
    assert_eq!(response.status(), StatusCode::SEE_OTHER);
    assert_eq!(header_of(&response, header::LOCATION), "/");
}

/// A router with one reading and one writing route, standing in for the
/// API's future write endpoints.
fn probe(fakes: &Fakes) -> Router {
    let name = |CurrentUser(user): CurrentUser| async move { user.display_name };
    Router::new()
        .route("/probe", get(name).post(name))
        .layer(from_fn_with_state(fakes.state.clone(), require_same_origin))
        .with_state(fakes.state.clone())
}

#[tokio::test]
async fn writes_with_the_session_cookie_must_come_from_the_web_app() {
    let fakes = Fakes::new();
    let cookie = format!("{SESSION_COOKIE}={}", fakes.sessions.sign_in_alice().await);
    let send = |method: &str, origin: Option<&str>, credentials: (&str, &str)| {
        let mut request = Request::builder()
            .method(method)
            .uri("/probe")
            .header(credentials.0, credentials.1);
        if let Some(origin) = origin {
            request = request.header(header::ORIGIN, origin);
        }
        probe(&fakes).oneshot(request.body(Body::empty()).unwrap())
    };
    let with_cookie = ("cookie", cookie.as_str());
    let with_token = ("authorization", "Bearer good");

    for (method, origin, credentials, expected) in [
        ("POST", Some(PUBLIC_URL), with_cookie, StatusCode::OK),
        (
            "POST",
            Some("https://evil.example"),
            with_cookie,
            StatusCode::FORBIDDEN,
        ),
        ("POST", None, with_cookie, StatusCode::FORBIDDEN),
        ("GET", None, with_cookie, StatusCode::OK),
        ("POST", None, with_token, StatusCode::OK),
    ] {
        let response = send(method, origin, credentials).await.unwrap();
        assert_eq!(
            response.status(),
            expected,
            "{method} {origin:?} {credentials:?}"
        );
    }
}

/// The provider's call on the back channel: a form post without cookie or
/// `Origin`.
fn backchannel_logout(body: &str) -> Request<Body> {
    Request::post("/api/v1/auth/backchannel-logout")
        .header(header::CONTENT_TYPE, "application/x-www-form-urlencoded")
        .body(Body::from(body.to_owned()))
        .unwrap()
}

#[tokio::test]
async fn backchannel_logout_ends_the_sessions_the_provider_names() {
    let fakes = Fakes::new();
    fakes.sessions.sign_in_alice().await;
    fakes.sessions.sign_in_alice().await;

    let response = fakes
        .send(backchannel_logout("logout_token=logout-alice"))
        .await;

    assert_eq!(response.status(), StatusCode::OK);
    assert_eq!(header_of(&response, header::CACHE_CONTROL), "no-store");
    assert!(fakes.sessions.by_token.lock().unwrap().is_empty());
}

#[tokio::test]
async fn backchannel_logout_refuses_invalid_tokens_and_reports_an_outage() {
    let fakes = Fakes::new();
    let token = fakes.sessions.sign_in_alice().await;

    let response = fakes.send(backchannel_logout("logout_token=forged")).await;
    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
    assert_eq!(header_of(&response, header::CACHE_CONTROL), "no-store");
    assert_eq!(json_body(response).await["code"], "invalid_logout_token");

    let response = fakes.send(backchannel_logout("other=1")).await;
    assert!(response.status().is_client_error());

    fakes.provider.down.store(true, Ordering::SeqCst);
    let response = fakes
        .send(backchannel_logout("logout_token=logout-alice"))
        .await;
    assert_eq!(response.status(), StatusCode::SERVICE_UNAVAILABLE);
    assert!(fakes.sessions.by_token.lock().unwrap().contains_key(&token));
}

#[tokio::test]
async fn adding_a_passkey_sends_the_browser_to_the_provider() {
    let fakes = Fakes::with_account_actions();
    let response = fakes
        .send(get_with_cookie("/api/v1/auth/add-passkey", None))
        .await;
    assert_eq!(response.status(), StatusCode::SEE_OTHER);
    assert_eq!(
        header_of(&response, header::LOCATION),
        "https://auth.example/auth?state=s1&kc_action=add"
    );
    assert_eq!(
        set_cookies(&response),
        [format!(
            "{LOGIN_COOKIE}=n1.v1.add-passkey; HttpOnly; SameSite=Lax; Secure; Path=/; Max-Age=1800"
        )]
    );
}

#[tokio::test]
async fn adding_a_passkey_fails_if_not_set_up_or_the_provider_is_down() {
    let down = Fakes::with_account_actions();
    down.provider.down.store(true, Ordering::SeqCst);
    for fakes in [Fakes::new(), down] {
        let response = fakes
            .send(get_with_cookie("/api/v1/auth/add-passkey", None))
            .await;
        assert_eq!(
            header_of(&response, header::LOCATION),
            "/settings?passkey=failed#passkeys-title"
        );
        assert_eq!(set_cookies(&response), Vec::<String>::new());
    }
}

#[tokio::test]
async fn coming_back_from_adding_a_passkey_tells_the_result_and_starts_no_session() {
    for (query, result) in [
        ("code=good&kc_action_status=success", "added"),
        ("code=bob&kc_action_status=success", "other_account"),
        ("code=forged&kc_action_status=success", "failed"),
        ("kc_action_status=success", "failed"),
        ("code=good&kc_action_status=cancelled", "cancelled"),
        ("code=good&kc_action_status=error", "failed"),
        ("code=good", "failed"),
        ("error=access_denied", "cancelled"),
        ("error=server_error", "failed"),
    ] {
        let fakes = Fakes::with_account_actions();
        let session = fakes.sessions.sign_in_alice().await;
        let response = fakes
            .send(get_with_cookie(
                &format!("/api/v1/auth/callback?state=s1&{query}"),
                Some(&format!(
                    "{LOGIN_COOKIE}=n1.v1.add-passkey; {SESSION_COOKIE}={session}"
                )),
            ))
            .await;
        assert_eq!(
            header_of(&response, header::LOCATION),
            format!("/settings?passkey={result}#passkeys-title"),
            "{query}"
        );
        assert!(
            set_cookies(&response)
                .iter()
                .all(|cookie| !cookie.starts_with(SESSION_COOKIE)),
            "{query}"
        );
        assert!(
            fakes
                .sessions
                .by_token
                .lock()
                .unwrap()
                .contains_key(&session)
        );
    }
}

#[tokio::test]
async fn deleting_a_passkey_goes_through_the_provider_and_back() {
    const ID: &str = "00000000-0000-0000-0000-000000000001";
    let fakes = Fakes::new();
    let response = fakes
        .send(get_with_cookie(
            &format!("/api/v1/auth/delete-passkey?id={ID}"),
            None,
        ))
        .await;
    assert_eq!(
        header_of(&response, header::LOCATION),
        format!("https://auth.example/auth?state=s1&kc_action=delete:{ID}")
    );
    assert!(
        set_cookies(&response)[0].starts_with(&format!("{LOGIN_COOKIE}=n1.v1.delete-passkey;"))
    );

    for (query, result) in [
        ("code=good&kc_action_status=success", "deleted"),
        ("code=good&kc_action_status=cancelled", "kept"),
        ("code=good&kc_action_status=error", "delete_failed"),
        ("error=server_error", "delete_failed"),
    ] {
        let response = fakes
            .send(get_with_cookie(
                &format!("/api/v1/auth/callback?state=s1&{query}"),
                Some(&format!("{LOGIN_COOKIE}=n1.v1.delete-passkey")),
            ))
            .await;
        assert_eq!(
            header_of(&response, header::LOCATION),
            format!("/settings?passkey={result}#passkeys-title"),
            "{query}"
        );
        assert_eq!(set_cookies(&response).len(), 1, "{query}");
    }

    let odd = get_with_cookie("/api/v1/auth/delete-passkey?id=x%26y", None);
    assert_eq!(fakes.send(odd).await.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn account_changes_go_through_the_provider_and_back() {
    for (path, action) in [
        ("change-password", "password"),
        ("change-email", "email"),
        ("add-totp", "totp"),
    ] {
        let fakes = Fakes::with_account_actions();
        let session = fakes.sessions.sign_in_alice().await;
        let start = fakes
            .send(get_with_cookie(&format!("/api/v1/auth/{path}"), None))
            .await;
        assert_eq!(
            header_of(&start, header::LOCATION),
            format!("https://auth.example/auth?state=s1&kc_action={action}")
        );
        assert!(set_cookies(&start)[0].starts_with(&format!("{LOGIN_COOKIE}=n1.v1.{path};")));

        for (query, result) in [
            ("code=good&kc_action_status=success", "done"),
            ("code=bob&kc_action_status=success", "other_account"),
            ("code=forged&kc_action_status=success", "failed"),
            ("code=good&kc_action_status=cancelled", "cancelled"),
            ("code=good&kc_action_status=error", "failed"),
            // The provider signed someone in, but did nothing else.
            ("code=good", "failed"),
        ] {
            let response = fakes
                .send(get_with_cookie(
                    &format!("/api/v1/auth/callback?state=s1&{query}"),
                    Some(&format!(
                        "{LOGIN_COOKIE}=n1.v1.{path}; {SESSION_COOKIE}={session}"
                    )),
                ))
                .await;
            assert_eq!(
                header_of(&response, header::LOCATION),
                format!("/settings?action={path}&result={result}#security"),
                "{query}"
            );
            // Only the attempt's cookie goes; no session starts.
            assert_eq!(set_cookies(&response).len(), 1, "{path} {query}");
        }

        let not_set_up = Fakes::new()
            .send(get_with_cookie(&format!("/api/v1/auth/{path}"), None))
            .await;
        assert_eq!(
            header_of(&not_set_up, header::LOCATION),
            format!("/settings?action={path}&result=failed#security")
        );
    }
}

#[tokio::test]
async fn deleting_an_authenticator_app_goes_through_the_provider_and_back() {
    const ID: &str = "00000000-0000-0000-0000-000000000003";
    let fakes = Fakes::new();
    let start = fakes
        .send(get_with_cookie(
            &format!("/api/v1/auth/delete-totp?id={ID}"),
            None,
        ))
        .await;
    assert_eq!(
        header_of(&start, header::LOCATION),
        format!("https://auth.example/auth?state=s1&kc_action=delete:{ID}")
    );
    let response = fakes
        .send(get_with_cookie(
            "/api/v1/auth/callback?state=s1&code=good&kc_action_status=success",
            Some(&format!("{LOGIN_COOKIE}=n1.v1.delete-totp")),
        ))
        .await;
    assert_eq!(
        header_of(&response, header::LOCATION),
        "/settings?action=delete-totp&result=done#security"
    );
}

#[tokio::test]
async fn a_password_change_that_ended_the_session_is_the_users_own() {
    for (path, result) in [("change-password", "done"), ("add-totp", "failed")] {
        let fakes = Fakes::with_account_actions();
        // The provider's back-channel logout came first.
        let response = fakes
            .send(get_with_cookie(
                "/api/v1/auth/callback?state=s1&code=good&kc_action_status=success",
                Some(&format!(
                    "{LOGIN_COOKIE}=n1.v1.{path}; {SESSION_COOKIE}=ended"
                )),
            ))
            .await;
        assert_eq!(
            header_of(&response, header::LOCATION),
            format!("/settings?action={path}&result={result}#security")
        );
    }
}

#[tokio::test]
async fn linking_an_account_goes_through_the_provider_and_back() {
    let fakes = Fakes::new();
    let session = fakes.sessions.sign_in_alice().await;
    let start = fakes
        .send(get_with_cookie(
            "/api/v1/auth/link-account?provider=github",
            None,
        ))
        .await;
    assert_eq!(
        header_of(&start, header::LOCATION),
        "https://auth.example/auth?state=s1&kc_action=link:github"
    );
    for (query, result) in [
        ("code=good&kc_action_status=success", "done"),
        ("code=bob&kc_action_status=success", "other_account"),
        ("code=good&kc_action_status=cancelled", "cancelled"),
        ("code=good&kc_action_status=error", "failed"),
    ] {
        let response = fakes
            .send(get_with_cookie(
                &format!("/api/v1/auth/callback?state=s1&{query}"),
                Some(&format!(
                    "{LOGIN_COOKIE}=n1.v1.link-account; {SESSION_COOKIE}={session}"
                )),
            ))
            .await;
        assert_eq!(
            header_of(&response, header::LOCATION),
            format!("/settings?action=link-account&result={result}#security"),
            "{query}"
        );
    }
    // Nothing that could change the request to the provider.
    let odd = fakes
        .send(get_with_cookie(
            "/api/v1/auth/link-account?provider=a%26prompt%3Dnone",
            None,
        ))
        .await;
    assert_eq!(
        header_of(&odd, header::LOCATION),
        "/settings?action=link-account&result=failed#security"
    );
}

fn unlink(session: &str, origin: &str, provider: &str) -> Request<Body> {
    Request::post("/api/v1/auth/unlink-account")
        .header(header::COOKIE, format!("{SESSION_COOKIE}={session}"))
        .header(header::ORIGIN, origin)
        .header(header::CONTENT_TYPE, "application/x-www-form-urlencoded")
        .body(Body::from(format!("provider={provider}")))
        .unwrap()
}

#[tokio::test]
async fn unlinking_an_account_needs_a_fresh_sign_in_and_the_web_app() {
    let fakes = Fakes::new();
    let session = fakes.sessions.sign_in_alice().await;

    // Not from another site, and not by following a link.
    let mut foreign = unlink(&session, "https://evil.example", "google");
    let refused = fakes.send(unlink(&session, "https://evil.example", "google"));
    assert_eq!(refused.await.status(), StatusCode::FORBIDDEN);
    // Browsers leave the session cookie out of another site's form
    // (`SameSite=Lax`), but not out of the way back from the provider.
    foreign.headers_mut().remove(header::COOKIE);
    let refused = fakes.send(foreign).await;
    assert_eq!(refused.status(), StatusCode::FORBIDDEN);
    assert_eq!(set_cookies(&refused), Vec::<String>::new());
    let link = fakes
        .send(get_with_cookie(
            "/api/v1/auth/unlink-account?provider=google",
            None,
        ))
        .await;
    assert_eq!(link.status(), StatusCode::METHOD_NOT_ALLOWED);

    let start = fakes
        .send(unlink(&session, "https://schplitt.example", "google"))
        .await;
    assert_eq!(start.status(), StatusCode::SEE_OTHER);
    assert_eq!(
        header_of(&start, header::LOCATION),
        "https://auth.example/auth?state=s1&max_age=300"
    );
    assert!(
        set_cookies(&start)[0].starts_with(&format!("{LOGIN_COOKIE}=n1.v1.unlink-account:google;"))
    );

    for (query, result) in [
        ("error=access_denied", "cancelled"),
        // The provider ignored `max_age`.
        ("code=good", "failed"),
        ("code=bob", "other_account"),
        ("code=forged", "failed"),
    ] {
        assert_eq!(come_back(&fakes, &session, "google", query).await, result);
        assert_eq!(*fakes.linked_accounts.linked.lock().unwrap(), ["google"]);
    }
    assert_eq!(
        come_back(&fakes, &session, "google", "code=fresh").await,
        "done"
    );
    assert!(fakes.linked_accounts.linked.lock().unwrap().is_empty());
}

#[tokio::test]
async fn the_only_way_to_sign_in_stays_linked() {
    let fakes = Fakes::new();
    let session = fakes.sessions.sign_in_alice().await;
    fakes.credentials.none.store(true, Ordering::SeqCst);
    assert_eq!(
        come_back(&fakes, &session, "google", "code=fresh").await,
        "last_sign_in_method"
    );
    assert_eq!(*fakes.linked_accounts.linked.lock().unwrap(), ["google"]);
}

/// Back from the provider to unlink the account; returns the result the
/// settings show.
async fn come_back(fakes: &Fakes, session: &str, provider: &str, query: &str) -> String {
    let response = fakes
        .send(get_with_cookie(
            &format!("/api/v1/auth/callback?state=s1&{query}"),
            Some(&format!(
                "{LOGIN_COOKIE}=n1.v1.unlink-account:{provider}; {SESSION_COOKIE}={session}"
            )),
        ))
        .await;
    header_of(&response, header::LOCATION)
        .strip_prefix("/settings?action=unlink-account&result=")
        .and_then(|rest| rest.strip_suffix("#security"))
        .unwrap()
        .to_owned()
}
