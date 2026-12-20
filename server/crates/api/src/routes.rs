//! The router: which path and method reach which handler.

pub mod account_review;
pub mod activity;
pub mod agent_settings;
pub mod asset_links;
pub mod auth_config;
pub mod balance;
pub mod category;
pub mod currency;
pub mod device;
pub mod entry;
pub mod exchange_rate;
pub mod expense;
pub mod group;
pub mod group_notification;
pub mod invite;
pub mod legal_links;
pub mod linked_account;
pub mod mcp;
pub mod me;
pub mod member;
pub mod passkey;
pub mod payment;
pub mod payment_details;
pub mod push_config;
pub mod receipt;
pub mod receipt_limits;
pub mod reminder;
pub mod server_info;
pub mod sign_in_method;
pub mod statistics;
pub mod sync;
pub mod web_session;

use axum::Router;
use axum::http::header;
use axum::middleware::from_fn_with_state;
use axum::routing::{any, get, post};
use utoipa::OpenApi;
use utoipa_axum::router::OpenApiRouter;
use utoipa_axum::routes;

use crate::openapi::ApiDoc;
use crate::origin_check::require_same_origin;
use crate::problem_details::Problem;
use crate::state::AppState;

/// The API's routes; those registered with `routes!` appear in the
/// `OpenAPI` document.
fn api() -> OpenApiRouter<AppState> {
    let v1 = OpenApiRouter::new()
        .routes(routes!(auth_config::get_auth_config))
        .routes(routes!(legal_links::get_legal_links))
        .routes(routes!(me::get_me, me::update_me, me::delete_me))
        .routes(routes!(me::get_account_deletion))
        .routes(routes!(passkey::list_passkeys))
        .routes(routes!(sign_in_method::get_sign_in_methods))
        .routes(routes!(linked_account::list_linked_accounts))
        .routes(routes!(linked_account::unlink_account))
        .routes(routes!(
            agent_settings::get_agent_settings,
            agent_settings::update_agent_settings
        ))
        .routes(routes!(agent_settings::approve_agent_app))
        .routes(routes!(agent_settings::reject_agent_app))
        .routes(routes!(agent_settings::remove_agent_app))
        .routes(routes!(agent_settings::create_agent_key))
        .routes(routes!(agent_settings::revoke_agent_key))
        .routes(routes!(account_review::list_pending_accounts))
        .routes(routes!(account_review::approve_account))
        .routes(routes!(account_review::reject_account))
        .routes(routes!(group::list_groups, group::create_group))
        .routes(routes!(
            group::get_group,
            group::update_group,
            group::delete_group
        ))
        .routes(routes!(member::add_placeholder))
        .routes(routes!(member::update_member, member::remove_member))
        .routes(routes!(payment_details::get_member_payment_details))
        .routes(routes!(category::list_categories, category::add_category))
        .routes(routes!(
            category::rename_category,
            category::delete_category
        ))
        .routes(routes!(category::restore_category))
        .routes(routes!(entry::list_entries))
        .routes(routes!(activity::list_activities))
        .routes(routes!(expense::list_expenses, expense::create_expense))
        .routes(routes!(
            expense::get_expense,
            expense::update_expense,
            expense::delete_expense
        ))
        .routes(routes!(payment::list_payments, payment::create_payment))
        .routes(routes!(
            payment::get_payment,
            payment::update_payment,
            payment::delete_payment
        ))
        .routes(routes!(receipt::list_receipts))
        .routes(routes!(
            receipt::upload_receipt,
            receipt::get_receipt,
            receipt::delete_receipt
        ))
        .routes(routes!(receipt::get_receipt_thumbnail))
        .routes(routes!(balance::get_balances))
        .routes(routes!(statistics::get_statistics))
        .routes(routes!(
            group_notification::get_group_notifications,
            group_notification::update_group_notifications
        ))
        .routes(routes!(reminder::list_reminders, reminder::remind_to_pay))
        .routes(routes!(
            device::register_device,
            device::get_device,
            device::delete_device
        ))
        .routes(routes!(device::update_device_notifications))
        .routes(routes!(push_config::get_push_config))
        .routes(routes!(server_info::get_server_info))
        .routes(routes!(receipt_limits::get_receipt_limits))
        .routes(routes!(currency::list_currencies))
        .routes(routes!(exchange_rate::get_exchange_rate))
        .routes(routes!(sync::pull_changes))
        .routes(routes!(sync::push_changes))
        .routes(routes!(invite::create_invite, invite::list_invites))
        .routes(routes!(invite::revoke_invite))
        .routes(routes!(invite::preview_invite))
        .routes(routes!(invite::accept_invite));
    OpenApiRouter::with_openapi(ApiDoc::openapi()).nest("/api/v1", v1.merge(browser_redirects()))
}

/// Browser redirects for the web app, not for API clients.
/// `CALLBACK_PATH` must match the callback route.
fn browser_redirects() -> OpenApiRouter<AppState> {
    OpenApiRouter::new()
        .route("/auth/login", get(web_session::start_login))
        .route("/auth/add-passkey", get(web_session::start_adding_passkey))
        .route(
            "/auth/change-password",
            get(web_session::start_changing_password),
        )
        .route("/auth/change-email", get(web_session::start_changing_email))
        .route("/auth/add-totp", get(web_session::start_adding_totp))
        .route("/auth/delete-totp", get(web_session::start_deleting_totp))
        .route(
            "/auth/link-account",
            get(web_session::start_linking_account),
        )
        .route(
            "/auth/unlink-account",
            post(web_session::start_unlinking_account),
        )
        .route(
            "/auth/delete-passkey",
            get(web_session::start_deleting_passkey),
        )
        .route("/auth/callback", get(web_session::finish_login))
        .route("/auth/logout", post(web_session::logout))
        // Called by the identity provider; registered there (realm file).
        .route(
            "/auth/backchannel-logout",
            post(web_session::backchannel_logout),
        )
}

/// The `OpenAPI` document, as `/api/v1/openapi.json` serves it.
#[must_use]
pub fn openapi() -> utoipa::openapi::OpenApi {
    api().into_openapi()
}

/// Builds the router for everything below `/api` plus operational endpoints.
///
/// # Panics
///
/// Never; the `OpenAPI` document always serialises.
pub fn router(state: AppState) -> Router {
    let (api, openapi) = api().split_for_parts();
    let document = openapi
        .to_pretty_json()
        .expect("the OpenAPI document serialises");
    api.route(
        "/api/v1/openapi.json",
        get(|| async { ([(header::CONTENT_TYPE, "application/json")], document) }),
    )
    // Unknown API paths answer with a problem, not with the web app's page.
    .route("/api", any(|| async { Problem::not_found() }))
    .route("/api/{*rest}", any(|| async { Problem::not_found() }))
    // Not below /api: Android looks for it here (ADR 0004).
    .route(
        "/.well-known/assetlinks.json",
        get(asset_links::get_asset_links),
    )
    // Must follow the routes: it applies to those registered before it.
    .method_not_allowed_fallback(|| async { Problem::method_not_allowed() })
    .route("/healthz", get(healthz))
    // AI agents (ADR 0012); 404 with `MCP=off`.
    .merge(mcp::routes(&state))
    .layer(from_fn_with_state(state.clone(), require_same_origin))
    .with_state(state)
}

/// Liveness probe for container healthchecks.
async fn healthz() -> &'static str {
    "ok"
}
