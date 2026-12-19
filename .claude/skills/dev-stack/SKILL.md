---
name: dev-stack
description: Start, check or stop the local Schplitt development stack (Rust server, SvelteKit web app, Flutter app on a device or emulator). Use when asked to run the app, start the dev environment, or verify a change end-to-end.
---

# Schplitt dev stack

All commands run from the repository root in WSL. Start long-running
processes in the background and report the URLs.

## Database and Keycloak

Both live in `deploy/compose.dev.yaml`; Keycloak is the profile `keycloak`.
They need `.env` in the repository root with all variables from
`.env.example`. If it is missing, do not create it yourself: ask the user to
run `cp .env.example .env` and choose passwords.

Start with Keycloak whenever login is involved, otherwise the database and
the receipt storage are enough. Stick to one variant during a session: switching recreates the
containers (data stays in the volumes).

```sh
# database and receipt storage
(cd deploy && podman compose --env-file ../.env -f compose.dev.yaml up -d)
podman wait --condition=healthy schplitt-dev_db_1 schplitt-dev_s3_1

# database, receipt storage and Keycloak
(cd deploy && podman compose --env-file ../.env -f compose.dev.yaml --profile keycloak up -d)
podman wait --condition=healthy schplitt-dev_db_1 schplitt-dev_s3_1 schplitt-dev_keycloak_1
podman wait schplitt-dev_keycloak-config_1      # prints 0 = realm applied
```

podman-compose prints "Error: creating container storage: the container name
… is already in use" for containers that already exist and then starts them;
that is expected and harmless.

### Receipt storage (SeaweedFS)

SeaweedFS with its S3 API on `127.0.0.1:8333`, user `schplitt` with the
secret `DEV_S3_SECRET_ACCESS_KEY` from `.env`. `cargo run --bin schplitt` and the storage
tests in `cargo test` read `S3_*` from `.env`; the bucket is created on the
first upload. Like the database password, the secret is read when the
container starts; changing it in `.env` needs a restart of the container,
not a reset.

### PostgreSQL

PostgreSQL 18 on `127.0.0.1:5432` (user and database `schplitt`, password
from `.env`). Run compose from `deploy/`: podman-compose 1.3 does not
resolve `-f deploy/…` from the repository root. `cargo run --bin schplitt` (debug build)
and `cargo test` read `DATABASE_URL` from `.env`.

The password is only set when the data volume is created. After changing it
in `.env`, the user has to reset the database, which deletes its development
data: `(cd deploy && podman compose --env-file ../.env -f compose.dev.yaml down -v)`
without the profile, then start again. Keycloak keeps running with its
users; the errors about its volume, pod and network still being in use are
expected.

### Keycloak

- Admin console: http://localhost:8180/admin (user `admin`, password
  `DEV_KEYCLOAK_ADMIN_PASSWORD` from `.env`; only set when the volume is
  created, like the database password).
- Realm `schplitt`, issuer `http://localhost:8180/realms/schplitt`. Users
  register themselves on the login page; e-mail verification and password
  reset are off in development (no SMTP).
- The realm comes from `deploy/examples/keycloak/config/realm-schplitt.yaml` and is
  applied in full on every start. After editing it, apply it with
  `podman start schplitt-dev_keycloak-config_1` and check
  `podman logs schplitt-dev_keycloak-config_1`. Never write a
  placeholder inside a comment there: substitution runs on the whole file.
- Phones and emulators reach Keycloak and the server through
  `adb reverse` (see Flutter app below), so the issuer stays
  `localhost:8180`.

## Server + built web app

```sh
(cd web && pnpm install && pnpm build)
(cd server && cargo run --bin schplitt)  # http://localhost:8080, /healthz → "ok"
```

The server applies pending migrations at startup. Debug builds read `.env`.
Required: `DATABASE_URL`, `PUBLIC_URL`, `OIDC_ISSUER`,
`OIDC_WEB_CLIENT_SECRET`. Optional: `BIND_ADDR` (default `0.0.0.0:8080`),
`STATIC_DIR` (default `../web/build`), `RUST_LOG` (default `info`),
`OIDC_AUDIENCE`, `OIDC_APP_CLIENT_ID`, `OIDC_APP_SCOPES`, `OIDC_WEB_CLIENT_ID`,
`OIDC_ADD_PASSKEY_PARAMS`.

## Web with hot reload

```sh
cd web && pnpm dev                  # http://localhost:5173
```

Vite passes `/api` on to the server on port 8080, so start the server too.
Sign in through http://localhost:5173: `PUBLIC_URL` and the realm's
redirect URIs point there, not to port 8080.

## Checking in a browser

There is no browser MCP server (Playwright's needs Google Chrome, which WSL
lacks). Use the Playwright that `web/` already installs:

- The E2E suite: `cd web && pnpm exec playwright test` (Chromium, Firefox
  and WebKit).
- A one-off end-to-end check against Keycloak, e.g. signing in: write a
  small Node script in the scratchpad that imports `playwright` from
  `web/node_modules`, registers a test user on the login page at
  http://localhost:5173 and goes through the flow. Afterwards delete the
  test user in Keycloak
  (`podman exec schplitt-dev_keycloak_1 /opt/keycloak/bin/kcadm.sh …`)
  and their row in `users`.

## Flutter app

1. List devices: `flutter devices`.
2. If none is listed:
   - Phone via Wi-Fi debugging: the user reads pairing IP:port and code from
     the phone, then `adb pair <ip>:<port>` and `adb connect <ip>:<port>`.
   - Windows emulator: `adb connect 127.0.0.1:5555` (mirrored networking).
3. Forward the web dev server and Keycloak to the device, so it reaches
   them as `localhost` like the browser does (tokens name
   `http://localhost:8180/realms/schplitt` as issuer and
   `http://localhost:5173` as audience; the app sends tokens only to the
   server they name, ADR 0002, so it talks to the server through Vite):
   `adb -s <device-id> reverse tcp:5173 tcp:5173` and
   `adb -s <device-id> reverse tcp:8180 tcp:8180`. Repeat after the
   device reconnects. The web dev server must run.
4. `cd app && flutter run -d <device-id> --dart-define=SCHPLITT_SERVER=http://localhost:5173`
   (`--flavor foss` for the F-Droid flavor). The define prefills the
   server address on the first screen.

## Stop

Stop the background processes started above. Do not kill unrelated processes.
The database and Keycloak may keep running; stop both with
`(cd deploy && podman compose --env-file ../.env -f compose.dev.yaml --profile keycloak stop)`.
Without `--profile keycloak`, `stop` and `down` leave Keycloak running. Only
use `down -v` when the user wants to delete development data: without the
profile it resets the database and the receipts, with `--profile keycloak` it also
deletes the registered Keycloak users.
