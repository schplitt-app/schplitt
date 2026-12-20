//! The `OpenAPI` document of the API. It is generated from the handlers'
//! annotations, served at `/api/v1/openapi.json` and committed as
//! `api/openapi.json`, from which the clients are generated (skill
//! `api-change`).

use utoipa::openapi::security::{ApiKey, ApiKeyValue, HttpAuthScheme, HttpBuilder, SecurityScheme};
use utoipa::{Modify, OpenApi};

/// Fixed parts of the document; the paths come from the router.
#[derive(OpenApi)]
#[openapi(
    info(
        title = "Schplitt API",
        description = "Share group expenses. Errors are RFC 9457 problem details; \
            `code` tells errors with the same status apart. Writes that send a `version` \
            only apply if nobody changed the object since (otherwise 409 `version_conflict`).",
        license(name = "AGPL-3.0-or-later", identifier = "AGPL-3.0-or-later"),
    ),
    tags(
        (name = "auth", description = "How the app signs in"),
        (name = "legal", description = "The operator's privacy policy and legal notice"),
        (name = "users", description = "The signed-in user"),
        (name = "ai", description = "What the user lets AI agents do: their limit, the AI apps that signed in, agent keys"),
        (name = "admin", description = "Admins approve new accounts, if the server asks for that"),
        (name = "groups", description = "Groups and their settings"),
        (name = "members", description = "Members of a group: users and placeholders"),
        (name = "categories", description = "Categories of a group's expenses"),
        (name = "expenses", description = "Expenses of a group and how they are split"),
        (name = "payments", description = "Money members gave each other, e.g. to settle up"),
        (name = "entries", description = "Expenses and payments in one list, filtered"),
        (name = "activities", description = "Who changed what in a group, and when"),
        (name = "receipts", description = "Photos and PDFs of an expense's receipts"),
        (name = "balances", description = "Who owes whom, and how to settle it"),
        (name = "statistics", description = "Where a group's money went"),
        (name = "currencies", description = "The currencies amounts may use"),
        (name = "exchange-rates", description = "The ECB reference rates entries in foreign currencies get"),
        (name = "invites", description = "Invite links to join a group"),
        (name = "devices", description = "Where push notifications go, and what about"),
        (name = "sync", description = "Offline clients: pull what changed, push their outbox"),
        (name = "server", description = "About the server itself"),
    ),
    security(("bearer" = []), ("session" = [])),
    modifiers(&SecuritySchemes),
)]
pub struct ApiDoc;

struct SecuritySchemes;

impl Modify for SecuritySchemes {
    fn modify(&self, openapi: &mut utoipa::openapi::OpenApi) {
        let components = openapi.components.get_or_insert_with(Default::default);
        components.add_security_scheme(
            "bearer",
            SecurityScheme::Http(
                HttpBuilder::new()
                    .scheme(HttpAuthScheme::Bearer)
                    .bearer_format("JWT")
                    .description(Some(
                        "An access token from the identity provider (mobile apps).",
                    ))
                    .build(),
            ),
        );
        components.add_security_scheme(
            "session",
            SecurityScheme::ApiKey(ApiKey::Cookie(ApiKeyValue::with_description(
                "schplitt_session",
                "The web app's session cookie, set by signing in through the server. Over \
                 HTTPS it is called `__Host-schplitt_session`. Requests other than GET, HEAD \
                 and OPTIONS must send `Origin` equal to the server's public URL.",
            ))),
        );
    }
}
