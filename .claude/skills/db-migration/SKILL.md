---
name: db-migration
description: Add or change the Schplitt database schema with a new SQLx migration, following the project's schema conventions, and test it against a fresh PostgreSQL. Use when a feature needs new tables, columns, constraints or indexes.
---

# Database migration

Migrations live in `server/migrations/` and are embedded into the server
binary (`infrastructure::postgres::MIGRATOR`). The server applies pending ones at
startup.

## Steps

1. Make sure the development database runs (skill `dev-stack`):
   `(cd deploy && podman compose --env-file ../.env -f compose.dev.yaml up -d)`.
2. Create the file with a UTC timestamp and a short snake_case description:
   `server/migrations/$(date -u +%Y%m%d%H%M%S)_<description>.sql`.
   One migration per pull request is the norm.
3. Write the SQL (conventions below). Start with a comment that says what
   the migration does and why.
4. Add or extend schema tests in `server/crates/infrastructure/tests/schema.rs`
   (`#[sqlx::test(migrator = "MIGRATOR")]`): every new constraint gets a test
   that checks the exact `ErrorKind` of the violation.
5. Run `cargo test -p infrastructure` in `server/`. Each test gets a fresh
   database with all migrations applied.
6. Run `cargo run --bin schplitt` once to apply the migration to the development database.
7. Once code uses `sqlx::query!` macros: run `cargo sqlx prepare --workspace`
   and commit `server/.sqlx/`. Builds without a database (CI, image build)
   must set `SQLX_OFFLINE=true`; otherwise the macros look for a
   `DATABASE_URL` (environment or `.env`) and fail without a database.

## Never edit an applied migration

Migrations only go forward (ADR 0009); rollbacks restore a database dump.
SQLx stores a checksum per migration and refuses to start if a migration
changed after it ran. Fix mistakes with a new migration. Only a migration
that exists on your branch alone may still be edited; then ask the user
before resetting the development database, which deletes its data:
`(cd deploy && podman compose --env-file ../.env -f compose.dev.yaml down -v)`
without the profile (Keycloak and its users stay), then start it again
(skill `dev-stack`).

## Schema conventions

- IDs: `uuid PRIMARY KEY DEFAULT uuidv7()`. Clients may supply their own
  UUIDv7 (offline creation, ADR 0007).
- Money: `bigint` minor units plus `text` currency with
  `CHECK (currency ~ '^[A-Z]{3}$')`. Never `numeric` or floats for amounts
  (ADR 0003). Exchange rates are `numeric(20, 10)` plus `rate_source`.
- Every table has `created_at` and `updated_at` (`timestamptz NOT NULL
  DEFAULT now()`); editable ones also `created_by`/`updated_by` referencing
  `users (id) ON DELETE SET NULL`.
- Synced tables (ADR 0007) have `version bigint NOT NULL DEFAULT 1` and
  `deleted_at timestamptz`. Child rows that are always replaced with their
  parent (like `expense_shares`) don't.
- Group data references members through `(group_id, member_id)` →
  `group_members (group_id, id)`, so rows can never point into another
  group. New group-scoped tables follow this pattern.
- Put limits in the database as well: `CHECK` lengths on text, positive
  amounts, allowed values for enum-like `text` columns.
- Index foreign keys that are queried (`<table>_<columns>_idx`).
- Secrets such as invite tokens are stored only as hashes.
