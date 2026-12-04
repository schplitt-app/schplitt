# Schplitt

Self-hostable app for sharing group expenses: Rust server (`server/`),
SvelteKit SPA (`web/`), Flutter app (`app/`), deployment files (`deploy/`),
ADRs (`docs/adr/`). Read the ADRs before changing architecture, money handling,
auth, sync or push.

## Environment

Development runs on Debian in WSL2 (mirrored networking). The repo lives in
`~/projects/schplitt`. Containers run with Podman (`podman compose`).
Android devices connect via `adb` (Wi-Fi debugging or the Windows emulator).

## Commands

| Where | Check | Test | Run |
|---|---|---|---|
| `server/` | `cargo clippy --all-targets -- -D warnings` | `cargo test` | `cargo run --bin schplitt` (port 8080, serves `../web/build`) |
| `web/` | `pnpm lint && pnpm check` | `pnpm test` | `pnpm dev` |
| `app/` | `flutter analyze` | `flutter test` | `flutter run` |

Use the `dev-stack` skill to start everything together.

CI (`.forgejo/workflows/ci.yaml`, ADR 0010) runs these checks for every
pull request on a self-hosted Forgejo runner; `images.yaml` (ADR 0010)
publishes the container images from `main`, `android.yaml` (ADR 0010)
the signed Android builds. Tags `server-v*`, `web-v*` (`web.yaml`) and
`app-v*` release a component (ADR 0010, `docs/releasing.md`). They pin the
same Rust, Node.js (images, web) and pnpm versions as `deploy/Dockerfile`,
the Playwright image (which brings its own Node.js) as
`web/pnpm-lock.yaml` and Flutter as the local SDK: change them together.
Renovate (`renovate.yaml`, `.forgejo/renovate.json5`, ADR 0010) opens the
update pull requests and groups these versions; a tool pinned in a
workflow needs a `# renovate:` comment and an entry in
`.forgejo/scripts/renovate-checksums.mjs`.

## Rules

- Code, identifiers, comments, commits and docs in English. UI texts go
  through translations (de, en): Paraglide in `web/messages/`, ARB in `app/`.
- Conventional Commits with scopes `server`, `web`, `app`, `deploy`, `docs`,
  `ci`; always `git commit -s`.
- `main` is protected: work on a branch and open a pull request.
- Money is `i64` minor units plus ISO 4217 code. Never use floats for amounts.
- Server layering: `domain` ← `application` ← `infrastructure`/`api` ←
  `server`. Permission checks live in use cases.
- Never write real secrets; only `.env.example` holds placeholders.
- Update the component's changelog (Unreleased) for user-visible changes:
  `server/CHANGELOG.md` (server, push gateway, `deploy/`),
  `web/CHANGELOG.md`, `app/CHANGELOG.md`. Each is released on its own
  (`docs/releasing.md`, ADR 0010).
