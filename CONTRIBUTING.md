# Contributing to Schplitt

Thanks for your interest! This document describes how we work.

## Workflow

1. Open an issue first for anything larger than a small fix.
2. Create a branch from `main` (`feat/…`, `fix/…`, `docs/…`).
3. Open a pull request. `main` is protected: every change needs a review
   and passing checks before it is merged.

## Commits

- [Conventional Commits](https://www.conventionalcommits.org):
  `feat(server): …`, `fix(app): …`, `docs: …`, `chore: …`.
  Scopes: `server`, `web`, `app`, `deploy`, `docs`, `ci`.
- Sign off every commit (`git commit -s`) to certify the
  [Developer Certificate of Origin](https://developercertificate.org).
  No CLA is required.
- Code, identifiers, commit messages and documentation are written in English.
  User-facing texts are translated (German and English).

## Checks before you push

```sh
# server/ (tests need the development database: cp .env.example .env, then
#          cd deploy && podman compose --env-file ../.env -f compose.dev.yaml up -d)
cargo fmt --all --check && cargo clippy --all-targets -- -D warnings && cargo test
# web/
pnpm lint && pnpm check && pnpm test
# app/
dart format --set-exit-if-changed . && flutter analyze && flutter test
```

The same checks, and a few more, run in CI for every pull request
(`.forgejo/workflows/ci.yaml`, ADR 0010): cargo-deny for the server's
dependencies (`server/deny.toml`), the licences of the web app's
dependencies, the end-to-end tests in Chromium, Firefox and
WebKit, and a check that committed generated files (`api/openapi.json`,
`web/src/lib/api/schema.d.ts`, the app's generated Dart code) match their
sources.

Dependencies are updated by Renovate (`.forgejo/renovate.json5`, ADR 0010),
which opens pull requests as schplitt-bot once a week. A new tool that a
workflow downloads gets a `# renovate:` comment above its `NAME_VERSION`
and an entry in `.forgejo/scripts/renovate-checksums.mjs`, which keeps its
`NAME_SHA256` in step.

## Architecture

The server follows a layered architecture, dependencies point inwards only:
`domain` ← `application` ← `infrastructure` / `api` ← `server`.
Significant decisions are recorded as ADRs in [`docs/adr/`](docs/adr/).
Add a new ADR when you change one of them.

## Licensing

By contributing you agree that your work is licensed under the license of the
directory you change (see [REUSE.toml](REUSE.toml)).
