# Schplitt

Self-hostable app for sharing group expenses. Groups record what they spend,
Schplitt keeps track of who owes whom and settles up at the end.

> **Status:** early development, not usable yet.

## Features (planned for the first release)

- Accounts via any OpenID Connect provider (Keycloak as reference setup)
- Multiple groups, invitations by link, members without an account
- Expenses with name, category, receipt photo and any currency
- Equal or unequal splits (shares, percentages, exact amounts)
- Offline capture in the mobile apps, synced when back online
- Overview, statistics and settlement with a minimal number of transfers
- Push notifications on Android and iOS

## Components

| Directory | What | Tech |
|---|---|---|
| `server/` | API and web hosting | Rust, Axum, SQLx, PostgreSQL |
| `web/` | Web app (Chromium, Firefox, Safari) | SvelteKit (SPA) |
| `app/` | Mobile app (iOS, Android, tablets) | Flutter |
| `deploy/` | Docker image and Compose files | Docker / Podman |
| `docs/` | Architecture decisions, self-hosting guide | Markdown |

## Development

Development happens on Linux (native or WSL2). Required: Rust (stable),
Node.js 24 with pnpm, Flutter (stable), Podman or Docker.

```sh
# Server (serves the built web app from ../web/build)
cd web && pnpm install && pnpm build && cd ..
cd server && cargo run --bin schplitt
# → http://localhost:8080, health check at /healthz

# Web with hot reload
cd web && pnpm dev

# Mobile app
cd app && flutter run
```

## Self-hosting

One compose file runs the server with the web app, PostgreSQL and the
receipt storage, optionally with Keycloak as the identity provider and the
push gateway: see [docs/self-hosting.md](docs/self-hosting.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Please report security issues as
described in [SECURITY.md](SECURITY.md).

## License

Server, web app and tooling: [AGPL-3.0-or-later](LICENSES/AGPL-3.0-or-later.txt).
Mobile app (`app/`): [MPL-2.0](LICENSES/MPL-2.0.txt).
The project follows the [REUSE](https://reuse.software) specification, see
[REUSE.toml](REUSE.toml).
