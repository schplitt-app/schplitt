# Server (Rust)

- Workspace crates in `crates/`; see ADR 0001 for the allowed dependency
  directions. `domain` must stay free of I/O, async runtimes and frameworks.
  `push-gateway` is a standalone binary without layers or a database
  (ADR 0008); it depends on no other crate of the workspace.
- Workspace lints: `unsafe_code = forbid`, clippy pedantic. Fix warnings,
  don't silence them; justify any `#[allow]` with a comment.
- File layout and naming: a file is named after the type or concept it
  holds, as a noun in `snake_case` (`settlement.rs`, `exchange_rate.rs`,
  `identify_user.rs`), never after a vague topic (`auth.rs`, `utils.rs`).
  Layers show in folders:
  - `domain/src/<concept>.rs`
  - `application/src/ports/<port>.rs` (traits) and
    `application/src/use_cases/<use_case>.rs`
  - `infrastructure/src/<technology>/<adapter>.rs`, e.g.
    `postgres/user_repository.rs` for `PgUserRepository`
  - `api/src/routes/<resource>.rs`, `api/src/extractors/<extractor>.rs`
  Nested modules use `ports.rs` next to `ports/`, not `ports/mod.rs`; the
  parent file declares the children and re-exports their main types.
- Authentication: handlers take `CurrentUser`, which accepts a bearer token
  or the web session cookie (ADR 0002). GET handlers must never change
  anything: browsers send the cookie along with cross-site navigations,
  and the `origin_check` middleware only checks other methods against
  `PUBLIC_URL`. The one exception is the sign-in callback, which the OIDC
  redirect makes a GET; the attempt's cookie protects it instead.
- Errors: `thiserror` enums per layer; the API maps them to RFC 9457 problem
  details. `anyhow` only in the `main.rs` of the binaries (`server`,
  `push-gateway`).
- Logging with `tracing`; never log personal data, tokens or amounts with names.
- Every domain rule gets unit tests; money and split logic also gets property
  tests (`proptest`).
- Test placement: unit tests always live in `<module>/tests.rs` behind
  `#[cfg(test)] mod tests;` (see `money.rs`), so every file looks the same
  and they can still reach private items. HTTP tests go through the router
  in `crates/api/tests/` (shared fakes in `tests/support/mod.rs`); schema
  tests in `crates/infrastructure/tests/`. A module that outgrows one file
  becomes a directory (see `oidc/`), with test helpers in their own file.
- Schema changes only through new migrations in `migrations/` (skill
  `db-migration`); never edit an applied one. `cargo test` needs the
  development database from `deploy/compose.dev.yaml` and `DATABASE_URL`
  from `.env` in the repository root.
- HTTP API: handlers and DTOs carry `utoipa` annotations; after changing
  them, regenerate `api/openapi.json` and the clients (skill `api-change`).
  Writes to synced objects send the `version` they are based on and get
  409 `version_conflict` if it is outdated (ADR 0007).
- Test doubles for ports live in `application::testing` (feature
  `testing`), so use case and HTTP tests share them.
