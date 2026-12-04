---
name: api-change
description: Add or change a Schplitt HTTP endpoint or DTO, keep the OpenAPI document (api/openapi.json) in step and regenerate the API clients. Use when a feature needs a new route, request or response field, error code, or a change to an existing one.
---

# API change

The server is the source of truth: handlers and DTOs in
`server/crates/api/` carry `utoipa` annotations, and the OpenAPI document is
generated from them. `api/openapi.json` is committed; clients are generated
from it. A test fails while the file is out of date.

## Steps

1. **Layers first.** Rules and permission checks go into the use case in
   `application` (policy `GroupAccess` for groups, ADR 0004), storage into a
   port and its adapter. The handler only parses, calls the use case and
   maps the result (ADR 0001).
2. **Handler** in `server/crates/api/src/routes/<resource>.rs`:
   - `pub(crate) async fn`, with a one-line `///` comment: it becomes the
     operation's summary.
   - `#[utoipa::path(...)]` with `tag`, a camelCase `operation_id`,
     `params` for path and query values, `request_body`, and **every**
     response, errors included:
     `(status = CONFLICT, description = "...", body = ProblemBody, content_type = "application/problem+json")`.
     Name the possible `code`s in the description.
   - Extractors: `CurrentUser`, then `PathParams`, `QueryParams`, and
     `JsonBody` last. They answer malformed input with problem details.
   - GET handlers never change anything (ADR 0002).
3. **DTOs** next to the handler: `#[derive(Serialize/Deserialize, ToSchema)]`,
   `#[serde(rename_all = "camelCase")]`; requests also get
   `deny_unknown_fields`. Requests are named `<Verb><Thing>Request`,
   responses `<Thing>Response`. IDs are `Uuid`, amounts `i64` minor units
   plus a currency code (ADR 0003), never floats. Parse strings into domain
   types (`Name`, `Currency`) in the handler and answer
   `Problem::invalid(code, detail)` (422) when that fails.
4. **Errors**: map the use case's error enum in one function per resource
   (see `routes/group.rs`). 404 for "not found or not a member", 403
   `forbidden`, 409 with a `code` such as `version_conflict`, 422 with a
   `code` for invalid values, 500 for storage errors (logged, no detail).
   New codes are snake_case and stay stable once released.
5. **Register** the handler in `server/crates/api/src/routes.rs` with
   `.routes(routes!(...))`; handlers of one path go into one `routes!`.
6. **Tests**: HTTP tests through the router in
   `server/crates/api/tests/<resource>.rs` with the in-memory adapters from
   `application::testing` (statuses, JSON shape, `code`s).
7. **Regenerate** in `server/`:
   `UPDATE_OPENAPI=1 cargo test -p api --test openapi`, then check the diff
   of `api/openapi.json`.
8. **Clients**:
   - TypeScript: `pnpm api:generate` in `web/` writes
     `web/src/lib/api/schema.d.ts`. Use its types (`components['schemas'][...]`)
     instead of hand-written interfaces.
   - Dart: `tool/generate_api.sh` in `app/` regenerates
     `app/packages/schplitt_api/lib` with openapi-generator (`dart-dio`,
     `built_value`; needs Java, downloads the pinned jar once). Commit
     the result. `packages/schplitt_api/pubspec.yaml` and
     `analysis_options.yaml` are hand-written and survive regeneration.
     `oneOf` schemas become a class with a `OneOf` value whose variants
     are `<Schema>OneOf<n>`; dates are `Date` and travel as `YYYY-MM-DD`.
9. **Check**: `cargo clippy --all-targets -- -D warnings` and `cargo test`
   in `server/`; `pnpm lint && pnpm check && pnpm test:unit --run` in
   `web/`; `flutter analyze && flutter test` in `app/`.
10. Add an `Unreleased` entry to the changelog of each component a user sees
    the change in (`server/`, `web/`, `app/CHANGELOG.md`).

## Compatibility

Clients in the field (the app, offline outboxes) may be older than the
server. Prefer additive changes: new optional request fields, new response
fields, new endpoints. Removing or renaming a field, an endpoint or a
`code` breaks them; ask the user before doing that.
