# Schplitt

Self-hostable app for sharing group expenses. Groups record what they spend,
Schplitt keeps track of who owes whom and settles up at the end.

> **Status:** release candidates for 0.1.0. Usable, but expect bugs and changes.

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

## Install the app (Android)

The app needs Android 7.0 or later and a Schplitt server: on first start it
asks for the server's address. So far there are only prereleases.

**With [Obtainium](https://github.com/ImranR98/Obtainium)**, which installs
the app from this repository's releases and finds updates. Add an app with
the source URL `https://github.com/schplitt-app/schplitt` and set:

| Option | Value |
|---|---|
| Include prereleases | on |
| Filter release titles by regex | `^App` |
| Filter links by regex | `foss` |

The title filter skips the releases of the server and the web app.

**By hand:** download `schplitt-foss.apk` from the newest *App* release
under [Releases](https://github.com/schplitt-app/schplitt/releases?q=app-v)
and open it on the phone. Android asks once whether the browser or file
manager may install apps. You have to look for updates yourself.

**Google Play and F-Droid** are planned; on Google Play, the app is in a
closed test.

The `foss` APK contains no Google libraries. For notifications it uses a
[UnifiedPush](https://unifiedpush.org) app such as [ntfy](https://ntfy.sh)
or, if you agree, the phone's Google services. All release APKs are signed
with the same certificate, whose SHA-256 fingerprint is:

```text
12:79:B3:CD:D5:01:6F:34:BF:93:CA:4D:3F:5F:78:28:66:50:48:67:8A:87:7A:08:50:AB:24:AF:1B:20:FC:96
```

How to check a download against the signed `SHA256SUMS` is described in
[docs/self-hosting.md](docs/self-hosting.md#8-updates).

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
