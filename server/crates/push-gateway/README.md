# Schplitt push gateway

Delivers the notifications Schplitt servers send to Android (FCM) and iOS
(APNs) devices of one app, with that app's credentials. Why it exists and
how it behaves: ADR 0008 in `docs/adr/`.

## Credentials

- **FCM:** in the Firebase console of the app's project, *Project
  settings → Service accounts → Generate new private key*. The JSON file
  is the service account key.
- **APNs:** in the Apple developer account, *Certificates, Identifiers &
  Profiles → Keys*, a key with *Apple Push Notifications service*. Apple
  offers the `.p8` file once; note its key ID and your team ID. The topic
  is the app's bundle ID.

Keep both files out of Git and readable only by the gateway.

## Keys for servers

```sh
schplitt-push-gateway new-key schplitt-home
```

prints a key and a line. The key goes into the server's
`PUSH_GATEWAY_KEY`, the line into the gateway's keys file. Restart the
gateway after changing the file. To block a server, delete its line.

## Configuration

| Variable | Default | |
|---|---|---|
| `BIND_ADDR` | `0.0.0.0:8090` | Where the gateway listens |
| `FCM_SERVICE_ACCOUNT_FILE` | – | The service account key (JSON) |
| `APNS_KEY_FILE` | – | The `.p8` key; needs the next three as well |
| `APNS_KEY_ID` | – | The key's ID |
| `APNS_TEAM_ID` | – | The developer account's team ID |
| `APNS_TOPIC` | – | The app's bundle ID |
| `GATEWAY_KEYS_FILE` | – | The keys file |
| `ALLOW_ANONYMOUS` | `off` | `on` lets servers without a key send |
| `RATE_LIMIT_PER_MINUTE` | `300` | Notifications per minute per key |
| `ANONYMOUS_RATE_LIMIT_PER_MINUTE` | `30` | The same per address, without a key |
| `CLIENT_ADDRESS` | `peer` | `x-forwarded-for` behind a reverse proxy |
| `RUST_LOG` | `info` | Log level |

FCM, APNs or both must be set up, and at least one server must be able to
send (a key in the file, or `ALLOW_ANONYMOUS=on`).

## Running it

Next to your own Schplitt server, the gateway needs no domain: run it in
the same container network, publish no port, and set the server's
`PUSH_GATEWAY_URL` to `http://push-gateway:8090` with its key. Only if
servers of others should use it, give it an HTTPS address behind a
reverse proxy and set `CLIENT_ADDRESS=x-forwarded-for`.

The container image is built from the repository root:

```sh
podman build -f deploy/Dockerfile --target push-gateway -t schplitt-push-gateway .
```

It has no shell; mount the credentials and the keys file read-only and
name them in the variables above. The image runs as user 65532, so the
files must be readable for it.

`GET /healthz` answers `ok` for health checks; `schplitt-push-gateway
healthcheck` asks it from inside the container and exits with 1 if the
gateway does not answer.
