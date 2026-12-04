# 1. Foundations

- Status: accepted
- Date: 2026-11-29

## Context

Schplitt is open source software for sharing group expenses. It needs a
server that runs on small machines, native apps for Android and iOS
(phones and tablets), and a web app for Chromium, Gecko and WebKit.

## Decision

### Records

Decisions that shape the code are recorded here, one ADR per topic, short:
context, decision, consequences. A change to a decision updates its ADR in
the same pull request.

### Stack

- **Server:** Rust with Axum, Tokio and SQLx on PostgreSQL: small memory
  footprint, one static binary, strong types for money.
- **App:** Flutter, one codebase for Android and iOS with adaptive layouts.
- **Web:** SvelteKit as a static single-page app, served by the server.
- **API:** the server generates an OpenAPI document (`api/openapi.json`);
  the Dart and TypeScript clients are generated from it.

Business rules live on the server; clients stay thin apart from offline
storage and sync (ADR 0007).

### Server layers

Dependencies point inwards only:

| Crate | Contains | Depends on |
|---|---|---|
| `domain` | entities, value objects, splitting and settlement | – |
| `application` | use cases, access policies, ports (traits) | `domain` |
| `infrastructure` | PostgreSQL, exchange rates, storage, push, OIDC | `application` |
| `api` | Axum handlers, DTOs, RFC 9457 errors | `application` |
| `server` | configuration and wiring | all |

Permission checks happen in use cases, not in handlers or repositories.

### Licences

- Server, web app, push gateway and tooling: AGPL-3.0-or-later, so hosted
  forks share their changes.
- App (`app/`): MPL-2.0, which app stores and F-Droid accept.
- Every file is covered by [REUSE](https://reuse.software) metadata in
  `REUSE.toml`. Contributions come under the Developer Certificate of
  Origin (`git commit -s`).

## Consequences

Two UI codebases (Dart and TypeScript) instead of one. More crates and
mapping code on the server, in exchange for core logic that is testable
without a database or HTTP.
