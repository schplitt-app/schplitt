# 9. Operations

- Status: accepted
- Date: 2026-11-29

## Context

Schplitt should run on any server or NAS with Docker or Podman, from the
same files for everyone, with sensible security defaults and updates that
can be rolled back.

## Decision

### Compose

- One file, `deploy/compose.yaml`, with settings in `deploy/.env`
  (template `deploy/.env.example`). Images are built from
  `deploy/Dockerfile` or named in `SCHPLITT_IMAGE` and `PUSH_GATEWAY_IMAGE`
  (ADR 0010).
- Always: the server with the web app, PostgreSQL 18 and SeaweedFS as S3
  store. Profile `push-gateway` adds the gateway on the internal network
  (`http://push-gateway:8090`). The identity provider runs separately
  (ADR 0002).
- TLS ends at a reverse proxy. Ports listen on 127.0.0.1 by default, with
  `CLIENT_ADDRESS=x-forwarded-for`; `SCHPLITT_BIND` moves them to a LAN
  address for a proxy elsewhere, and `TRUSTED_PROXIES` (Keycloak:
  `KC_PROXY_TRUSTED_ADDRESSES`) then names it, so the header counts from
  the proxy only. Unset, any peer is trusted, which keeps existing
  installations working. `deploy/Caddyfile.example` shows Caddy.
- Data lives in named volumes, or in host directories via `DB_DATA` and
  `S3_DATA`.

### Hardening

- Own containers run with a read-only root file system, no capabilities
  and `no-new-privileges`; all logs rotate.
- The server is no database superuser: the setup service `server-db`
  creates the role `schplitt_server` (`SERVER_DB_PASSWORD`) on every `up`,
  which runs the migrations and the app.
- SeaweedFS exposes only its S3 gateway, with a key; master, volume and
  filer listen on loopback.
- The web app gets a Content Security Policy header. The server hashes the
  inline scripts of the built `index.html` at start:
  `default-src 'self'; script-src 'self' 'sha256-…'; style-src 'self'
  'unsafe-inline'; img-src 'self' data: blob:; object-src 'none';
  base-uri 'none'; form-action 'self' <issuer origin>;
  frame-ancestors 'none'`. Receipts keep `default-src 'none'; sandbox`.

### Migrations and updates

- SQLx migrations run at start and only go forward; an applied migration
  is never edited. Mistakes are fixed by a new migration.
- Rolling back means restoring the `pg_dump` taken right before the update
  and starting the previous image. Every update starts with that dump.
- A backup holds the database dump, SeaweedFS's data directory, the
  provider's data and `.env`.

## Consequences

Each migration is one reviewable file, and rollbacks restore schema and
data together, losing what was written in between. Scripts and fonts must
come from the app's own origin. Schplitt itself needs about 1 GB of
memory.
