# Self-hosting Schplitt

Schplitt runs with Docker Compose on any Linux server or NAS: the server
with the web app, PostgreSQL and SeaweedFS for receipts, and optionally
the push gateway. People sign in at an identity provider of your choice;
`deploy/examples` has ready setups for Rauthy and Keycloak (ADR 0002).
Why it is set up this way: ADR 0009. [vps.md](vps.md) walks through a
rented server with Debian, Caddy and nightly backups.

## What you need

- Docker Engine with Compose v2. Podman works with the limits named in
  `deploy/compose.yaml`.
- About 1 GB of memory; Rauthy adds about 100 MB, Keycloak 1 GB or more.
- A domain name for Schplitt and one for the identity provider pointing
  to the host, and a reverse proxy with HTTPS, such as Caddy.
- To build the images: internet access and a few GB of disk space. Or
  pull the published images for amd64 and arm64 instead: name them in
  `SCHPLITT_IMAGE` and `PUSH_GATEWAY_IMAGE` and leave out `--build`
  below. Releases are tagged with their version (for example `0.1.0`,
  see [Releases](#releases)).

## 1. Settings

```sh
git clone https://github.com/schplitt-app/schplitt.git
cd schplitt/deploy
cp .env.example .env && chmod 600 .env
```

Fill in `.env`; every variable is explained there. Generate each secret
with `openssl rand -hex 24`. A server open to everyone may want to limit
what one user takes up: `MAX_GROUPS_PER_USER` bounds the groups a user is
in, `MAX_GROUP_MEMBERS` the members with an account per group (default
100), `MAX_AI_CLIENTS_PER_USER` the AI apps and agent keys a user lets in
(default 3). New groups start with twelve usual categories in their
creator's language; `CATEGORIES_FILE` sets others
(`deploy/schplitt-config/README.md`).

## 2. Identity provider

Schplitt stores no passwords. People sign in at an OpenID Connect
provider (ADR 0002), which Schplitt does not bring along (ADR 0002).
Start it before Schplitt. Each example in `deploy/examples` is a Compose
project of its own; Schplitt reaches it by its public address through the
reverse proxy, like any provider.

### Rauthy (`deploy/examples/rauthy`)

A small provider (about 100 MB of memory, its own embedded database):
anyone can register with their e-mail address, with a password or a
passkey, in German, English and more.

```sh
cd deploy/examples/rauthy
./setup-env.sh                            # writes .env; check it, fill in the rest
docker compose up -d
docker compose logs rauthy | grep -i password
./setup-env.sh --switch                   # points deploy/.env at Rauthy
```

`setup-env.sh` writes `.env` with fresh secrets and takes the addresses,
the bind address (`KEYCLOAK_BIND`, for a proxy on another machine)
and SMTP settings from `deploy/.env` where it has them, also from an
earlier Keycloak setup; `--switch` sets `OIDC_ISSUER` and the web
client's secret in `deploy/.env` and keeps the old file as
`deploy/.env.before-rauthy`.

The last line shows the first password of Rauthy's admin
(`RAUTHY_ADMIN_EMAIL`); sign in at `https://<RAUTHY_HOST>/auth/v1/admin`
and change it. `rauthy-clients` sets up Schplitt's two clients on every
`up` and must end with exit code 0. In `deploy/.env` then set
`OIDC_ISSUER=https://<RAUTHY_HOST>/auth/v1/` (with the trailing slash)
and the same `OIDC_WEB_CLIENT_SECRET`. Rauthy wants that secret to have
at least 64 characters (`openssl rand -hex 32`). With
`OIDC_ACCOUNT_URL=https://<RAUTHY_HOST>/auth/v1/account`, "Security" in
Schplitt's settings links to the page where people change their password,
address and passkeys. People who delete their
Schplitt account delete their Rauthy account in Rauthy's account page.

The example needs Docker Compose: Podman cannot start Rauthy after the
one-shot `rauthy-bootstrap`. With Podman, run `docker compose` as
`podman compose`, first `up rauthy-bootstrap`, then `up -d --no-deps
rauthy`, then `up --no-deps rauthy-clients`.

### Keycloak (`deploy/examples/keycloak`)

Keycloak with its own PostgreSQL and the realm `schplitt` from
`deploy/examples/keycloak/config/realm-schplitt.yaml`: anyone can register
with their e-mail address, in German or English, unless you turn that off
(below).

```sh
cd deploy/examples/keycloak
cp .env.example .env && chmod 600 .env    # fill it in
docker compose up -d
```

`keycloak-config` applies the realm and must end with exit code 0
(`docker compose logs keycloak-config`). In `deploy/.env` set
`OIDC_ISSUER=<KEYCLOAK_URL>/realms/schplitt`, the same
`OIDC_WEB_CLIENT_SECRET` and the same `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`.
The realm's client `schplitt-accounts` lets the server delete people's
Keycloak account with their Schplitt account (ADR 0004). Its service
account may manage the realm's users, so keep the secret as safe as the
others.
The login pages and Keycloak's e-mails use the theme in
`deploy/examples/keycloak/themes/schplitt` (ADR 0002): Schplitt's colours,
font and name, and German that says "du".
`deploy/examples/keycloak/check-theme.sh` tells whether it still covers
the Keycloak version in its `compose.yaml`.

**Security in Schplitt's settings**: to let people change how they sign
in, on the web and in the app, set in `deploy/.env`:

```sh
OIDC_ADD_PASSKEY_PARAMS=kc_action=webauthn-register-passwordless
OIDC_CHANGE_PASSWORD_PARAMS=kc_action=UPDATE_PASSWORD
OIDC_ADD_TOTP_PARAMS=kc_action=CONFIGURE_TOTP
# Only with KEYCLOAK_EMAIL_ENABLED=true in the example's .env:
OIDC_CHANGE_EMAIL_PARAMS=kc_action=UPDATE_EMAIL
```

An installation from before these settings also runs `docker compose up
-d` in the example once, which turns changing the address on in the
realm and lets the server read the login providers. Keycloak may ask
people to sign in again first, if they last did a while ago. The
settings list passkeys and authenticator apps and delete them; this
needs `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`. With that secret, "Security"
also links and unlinks accounts of every login provider you turned on in
Keycloak, such as Google. Someone who lost a phone changes their
password and ticks "Sign out from other devices".

**Keycloak's account page** (`/realms/schplitt/account/`) is off in the
example, as Schplitt's settings take its place. Updating an installation
that still has it, keep this order, or signed-in people cannot change
their password in between:

1. Set the variables above in `deploy/.env` and update Schplitt.
2. Let people update the app: up to 0.1.0-rc.14 it links to the page when
   a passkey went to another account.
3. Run `docker compose up -d` in the example, which turns the page off.

To turn it on again, set `enabled: true` for the client `account-console`
in `config/realm-schplitt.yaml`. With a Keycloak of your own, whose page
stays on, let "Security" link to it with
`OIDC_ACCOUNT_URL=<issuer>/account/`; without
`KEYCLOAK_ACCOUNTS_CLIENT_SECRET` people need it to delete passkeys.

**Passkeys**: the login page offers them next to the password. A passkey
belongs to the host name of `KEYCLOAK_URL`: changing it makes all
passkeys useless, so people then need their password, Google or a reset
by e-mail.

**Sign-in with Google** is off by default. To offer it, create a project
in the [Google Cloud Console](https://console.cloud.google.com/), set up
its OAuth consent screen (external, scopes `openid`, `email` and
`profile`, published to production) and an OAuth client of type "Web
application" with the redirect URI
`<KEYCLOAK_URL>/realms/schplitt/broker/google/endpoint`. Put its ID and
secret into `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` in the
example's `.env`, set `GOOGLE_SIGN_IN=true` and run `docker compose up -d`.
The login page then offers "Sign in with Google". Google learns when
people sign in that way; name it in your privacy policy. Other login
providers, such as GitHub, you add in Keycloak's admin console (Identity
providers); `keycloak-config` leaves them alone. Leave their "First login
flow override" empty: they then follow `SELF_REGISTRATION` like Google and
create no accounts when it is `false`.

**Only accounts you create**: set `SELF_REGISTRATION=false` (lowercase
`true` or `false`; anything else stops `keycloak-config`) in the
example's `.env` and run `docker compose up -d`. The login page then has
no "Register" link, and the first sign-in with Google links Google
without asking to the account that has the same address; for any other
address it says there is no account. Before you close registration,
delete accounts whose address was never confirmed (Users, column "Email
verified"): whoever signs in with Google under that address would share
the account with whoever created it. Turn on only login providers that
confirm addresses themselves, for the same reason. And unlinking an
account in Schplitt's settings keeps it out only until the next sign-in
with it, which links it again: to shut someone out, delete or disable the
account in Keycloak, or turn the provider off.

To let someone in, open the admin console, realm `schplitt`, Users, "Add
user": their e-mail address, first and last name, "Email verified" on.
People who sign in with Google need nothing more. For a password, on the
user's tab Credentials, either "Set password" with "Temporary" on sets
one you pass on and they change at the first sign-in, or, with e-mail
on, "Credential reset" with the action "Update Password" mails them a
link to choose one. Keycloak does not tell you when someone would like
an account; they have to ask you.

Keycloak's admin console is at `<KEYCLOAK_URL>/admin`, user `admin` with
`KEYCLOAK_ADMIN_PASSWORD`. Keycloak calls this admin temporary; you may
keep it. Turn on two-factor authentication for it in the master realm.
keycloak-config does not sign in as this admin but with the service
account `keycloak-config` and `KEYCLOAK_CONFIG_CLIENT_SECRET`, which
Keycloak creates at the first start; Keycloak calls it temporary as
well, and it has to stay. Keep the master realm away from the internet,
as `deploy/Caddyfile.example` does, so that only the admin console's
sign-in, which asks for the second factor, is reachable.

An installation set up before this service account creates it once:
set `KEYCLOAK_CONFIG_CLIENT_SECRET` in `.env`, then, with Keycloak
stopped for a minute (the container passes the secret on as
`KC_BOOTSTRAP_ADMIN_CLIENT_SECRET`):

```sh
cd deploy/examples/keycloak
docker compose stop keycloak
docker compose run --rm keycloak bootstrap-admin service \
  --client-id keycloak-config --client-secret:env KC_BOOTSTRAP_ADMIN_CLIENT_SECRET
docker compose up -d
```

After that, the master realm's step "Direct Grant - Conditional OTP"
may go back to "Conditional" if it was set to "Disabled" for
keycloak-config.

### A provider you already run

Register two clients there:

| Client | Type | Redirect URI | After sign-out |
|---|---|---|---|
| `schplitt-web` | confidential, code flow with PKCE (S256) | `<PUBLIC_URL>/api/v1/auth/callback` | `<PUBLIC_URL>/` |
| `schplitt-app` | public, code flow with PKCE (S256) | `de.schepel.schplitt://oauth` | `de.schepel.schplitt://oauth` |

Any provider that speaks OIDC works if it meets these (ADR 0002):

- Tokens are JWTs signed with RS256, RS384, RS512, ES256, ES384 or EdDSA.
- The app's access tokens carry `PUBLIC_URL` in `aud` and name
  `schplitt-app` in `azp` or `client_id`. Set `PUBLIC_URL` as a fixed
  audience of the app's client if the provider allows that (Keycloak: an
  audience mapper; Rauthy: `default_aud`). A provider that takes
  resource indicators (RFC 8707) instead gets the URL with
  `OIDC_RESOURCE_INDICATOR=on`. The app checks the audience too: it sends
  a token only to the server named in it (ADR 0002), so leave
  `OIDC_AUDIENCE` empty. A provider that can do neither cannot be used.
- Other client names go into `OIDC_WEB_CLIENT_ID` and
  `OIDC_APP_CLIENT_ID`. Who may register is up to the provider.
- If it supports OIDC back-channel logout, register
  `<PUBLIC_URL>/api/v1/auth/backchannel-logout` for `schplitt-web`, with
  the session (`sid`) required: signing out at the provider then ends the
  web session too (ADR 0002).
- If people sign up at the provider and it can send them on after they
  confirm their address, send those from `schplitt-app` to
  `<PUBLIC_URL>/signed-up`: that page offers to open the app, which then
  signs them in. Those from `schplitt-web` go to `<PUBLIC_URL>/`.

Before starting Schplitt, let it look at the provider:

```sh
docker compose run --rm --no-deps schplitt check-idp
```

It reads the provider's discovery document and keys and says what is
missing, what is optional, and what to check by hand in the provider's
settings.
When people delete their Schplitt account, their account at your
provider stays; Schplitt tells them to delete it there as well. The
server ignores `KEYCLOAK_ACCOUNTS_CLIENT_SECRET` unless `OIDC_ISSUER` is
a Keycloak realm. With a Keycloak of your own, either create a
confidential client `schplitt-accounts` with a service account that has
the role `manage-users` of `realm-management`, or leave the secret
empty; otherwise deleting an account fails.

The app only asks its user for the server's address. It reads the issuer,
its client ID and the scopes to request from `GET /api/v1/auth-config`.
The scopes come from `OIDC_APP_SCOPES` (default
`openid profile email offline_access`). Without `offline_access`, or
whatever your provider calls long-lived refresh tokens, the app's users
have to sign in again once their session at the provider ends.

Either way, the server container must reach `OIDC_ISSUER` under its
public name. If the host cannot reach its own public address (a router
without NAT loopback), point the name to the host in a
`compose.override.yaml`:

```yaml
services:
  schplitt:
    extra_hosts: ["auth.example.org:host-gateway"]
```

## 3. E-mail (identity provider)

The provider sends mails to verify addresses and reset passwords through
an SMTP server: `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`
and `SMTP_FROM` in the example's `.env`. Rauthy needs one to register
anyone. Keycloak sends mail only with `KEYCLOAK_EMAIL_ENABLED=true`.

**Gmail** works for a few hundred mails a day:

1. Turn on 2-Step Verification for the Google account.
2. Create an app password at <https://myaccount.google.com/apppasswords>.
3. In the example's `.env`: `SMTP_HOST=smtp.gmail.com`, `SMTP_PORT=587`, the Gmail
   address as `SMTP_USER` and `SMTP_FROM`, and the app password without
   spaces as `SMTP_PASSWORD`.

The app password opens the whole mailbox, and recipients see the
address. A separate Google account just for Schplitt keeps your own
mailbox out of reach of the server.

## 4. Start

In `deploy/`, once the identity provider runs:

```sh
docker compose run --rm --no-deps schplitt check-idp
docker compose up -d --build
docker compose ps
```

The first build takes a few minutes. `check-idp` must name nothing as
`FAIL`. `schplitt` turns healthy once its migrations ran.

## 5. Reverse proxy

`deploy/Caddyfile.example` shows Caddy in front of Schplitt and the
identity provider of an example. It passes the client's address in
`X-Forwarded-For`, which the rate limits use
(`CLIENT_ADDRESS=x-forwarded-for`), and allows the provider's admin
pages only from private networks. The provider and the server call each
other through the proxy, by their public addresses: the server checks
tokens against `OIDC_ISSUER`, and the provider reports sign-outs to
`<PUBLIC_URL>/api/v1/auth/backchannel-logout`. Both host names must
resolve to the proxy on this host too.

**A proxy on another machine** cannot reach 127.0.0.1. Set
`SCHPLITT_BIND` (and `RAUTHY_BIND` or `KEYCLOAK_BIND`) to this host's LAN address (IPv6 in
brackets, such as `[fd00::20]`), point the proxy there, and name the
proxy's address in `TRUSTED_PROXIES` (and `KEYCLOAK_TRUSTED_PROXIES` for
Keycloak): only requests from there may say whom they forward, so nobody
else can send their own `X-Forwarded-For` and evade the rate limits.
Still let only the proxy reach those ports, or anyone could open the
provider's admin pages past the proxy's restriction. Published ports of
Docker and Podman bypass the host's input rules, as the traffic is
forwarded to the containers. Filter it in a table of your own, which
`nftables.service` loads at boot before the network comes up, so before
any container publishes a port. With this host at 192.168.1.20, the proxy
at 192.168.1.10 and the default ports, write
`/etc/nftables.d/schplitt-proxy.nft`:

```nft
table inet schplitt-proxy
flush table inet schplitt-proxy
table inet schplitt-proxy {
	chain forward {
		type filter hook forward priority filter - 10; policy accept;
		ct direction original ct original ip daddr 192.168.1.20 \
			ct original proto-dst { 8080, 8280 } ip saddr != 192.168.1.10 drop
	}
}
```

(8280 is Rauthy's port, 8180 Keycloak's; for IPv6 add a rule with
`ip6 daddr` and `ip6 saddr`.) Add `include "/etc/nftables.d/*.nft"` at
the end of `/etc/nftables.conf`, run `sudo systemctl enable nftables`,
and load the table now with `sudo nft -f
/etc/nftables.d/schplitt-proxy.nft`; `sudo nft list table inet
schplitt-proxy` shows it. Debian's `/etc/nftables.conf` begins with
`flush ruleset`, which is fine at boot but removes Docker's and Podman's
rules if you restart `nftables.service` while containers run: load
single files instead, or restart the containers afterwards.

The rule matches the address and port the client connected to
(`ct original`), before they were translated to the container's.
Traffic between the containers goes to their own addresses and passes,
so a setup job such as `rauthy-clients` still reaches the provider. A
drop in any table is final, whatever Docker's or Podman's own rules
accept. This holds for Docker and for Podman run as root. Rootless
Podman passes published ports through a process of its own, so the
traffic is local, not forwarded, and the server sees that process's
address instead of the proxy's: put the proxy on this host, or run the
containers as root.

### Invite links and the app

An invite link opens the web app's invite page, which offers to open the
invite in the app (`schplitt://invite`, ADR 0004). Android opens links
of one domain straight in the app if that domain vouches for it in
`/.well-known/assetlinks.json`. The app names that domain when it is
built (`schplitt.appLinkHost` in `app/android/gradle.properties`); for
that server, set `ANDROID_APP_CERT_FINGERPRINTS` to the SHA-256
fingerprints of the certificates the app is signed with (for Google Play
the app signing key from the Play Console), as `keytool -list -v` prints
them. Other servers leave it empty and answer 404.

### Privacy policy and legal notice

A server open to others usually needs a privacy policy, and in Germany a
legal notice (Impressum). They name you and what your server does, so
Schplitt doesn't ship them: write your own pages and put their absolute
addresses into `PRIVACY_POLICY_URL` and `LEGAL_NOTICE_URL` in
`deploy/.env`. The web app and the app link to them on the sign-in page
and in the settings (`GET /api/v1/legal-links`). The pages may live on
any host; [vps.md](vps.md) serves them from the reverse proxy next to
Schplitt.

### Approving new accounts

Anyone who can register at the identity provider can use your server. To
decide who may, set in `deploy/.env`:

- `ACCOUNT_APPROVAL=on` and `ADMIN_EMAILS` with your address, exactly as
  the provider knows it (several separated by commas). Admins need no
  approval.
- `SMTP_HOST`, `SMTP_USER`, `SMTP_PASSWORD` and `SMTP_FROM` for the
  server's own mail; the provider's SMTP settings (section 3) do not
  reach it. The same mailbox works for both. `SMTP_SECURITY` is
  `starttls` (port 587, default) or `tls` (port 465).

Then `docker compose up -d`. People who sign in for the first time see
that their account waits; you get a mail with a link to
`<PUBLIC_URL>/admin/accounts`, which also opens from the account menu in
the web app. Approving lets them in at once; declining deletes the account,
at Keycloak too if the server may (`KEYCLOAK_ACCOUNTS_CLIENT_SECRET`).
Either way they get a mail. Everyone who had an account before stays
approved. Without `SMTP_HOST`, nobody gets mail: look at the page
yourself now and then.

Approval works with registration open at the provider. To let in only
people you create accounts for instead, close registration there
(Keycloak: `SELF_REGISTRATION=false`, above).

### AI apps

Claude, Gemini, Le Chat and other AI apps can use Schplitt for their
users through the endpoint `<PUBLIC_URL>/mcp` (Model Context Protocol,
ADR 0012): reading groups, entries and balances, and recording or
changing expenses and payments, never deleting. Users find the address
under Account → "AI apps" and add it in the AI app once; they then sign
in with their usual account and agree on a consent screen. The AI app
calls your server from its vendor's cloud, so this works only on a
server the internet reaches.

Claude, ChatGPT and Le Chat are connected with that: they return only
to their vendor's own callback, so only their app gets the token
(`TRUSTED_AI_APP_CALLBACKS` in `.env`, `none` to ask for them too). The
server reads the return addresses at Keycloak, so this needs
`KEYCLOAK_ACCOUNTS_CLIENT_SECRET`; without it these apps wait as well.
Any other app that signed in, Gemini included, sees nothing until the
user allows it in Schplitt's settings, which show its name and where
its tokens go. Approving the vendors' apps at once counts against the
same limit; past it they wait too. There
users also choose how far their AI apps may go (from nothing to
changing others' entries; at first reading and recording), and create keys
for clients that cannot sign in themselves, such as a local model with
Ollama. A user has at most 3 approved apps and keys together
(`MAX_AI_CLIENTS_PER_USER` in `.env`). Owners set a limit for each group
in its settings; the lower one counts, and an AI never does more than the
member may. Agents' writes are limited to 30 at once, then one every two
minutes per user.

The provider issues these apps tokens for `<PUBLIC_URL>/mcp` with the
scope `schplitt:agent`; the server accepts no others there, and the REST
API refuses these. With the Keycloak example that is set up already:

- The realm has the scope. Claude, Gemini and Le Chat register with a
  client ID metadata document on their vendor's site, from the domains
  in the realm's client policy `ai-apps` (`claude.ai`, `claude.com`,
  `gemini.google.com`, `chat.mistral.ai`). This uses Keycloak's
  experimental features `cimd` and `resource-indicators`, which the
  example's `compose.yaml` turns on, and Keycloak must reach those
  sites.
- Any other app registers itself (dynamic client registration), as
  long as `AI_APP_REGISTRATION` in the example's `.env` is `open` (the
  default): the service `keycloak-ai-apps` deletes Keycloak's
  "Trusted Hosts" policy for anonymous registrations on every `up`.
  With `vendors` it brings the policy back, and only the domains above
  may register. Up to 1000 apps may register; raise "Max Clients Limit"
  in the realm file if users need more.
- To show where an app's tokens go, the server reads its client with the
  account `schplitt-accounts` (`KEYCLOAK_ACCOUNTS_CLIENT_SECRET`, role
  `view-clients`). Without it users see only the name the app chose.
- With the same account (role `manage-clients`) the server deletes, once
  a day, the clients apps registered themselves that no user connected
  for 7 days (`UNUSED_AI_CLIENT_DAYS` in `.env`, 0 keeps them), so
  registrations nobody uses do not fill the limit.

Other providers need the same: a scope `schplitt:agent` whose tokens
carry `<PUBLIC_URL>/mcp` as their audience, and a way for AI apps to
register.

To turn the endpoint off, set `MCP=off` in `deploy/.env`; the settings
then don't offer it. Users who connect an AI app share what it reads
with its vendor; mention that in your privacy policy.

## 6. Push notifications (optional)

The official app's notifications through FCM and APNs need a push
gateway with the app's credentials (`server/crates/push-gateway`).
UnifiedPush works without one.

1. Put the credentials into `deploy/push-gateway/`, readable for user
   65532 (`chmod 644`), and name them in `.env`
   (`FCM_SERVICE_ACCOUNT_FILE=/config/…`, `APNS_*`).
2. Make a key for the server:

   ```sh
   docker compose --profile push-gateway run --rm push-gateway new-key schplitt
   ```

   It prints a key and a line. The line goes into
   `deploy/push-gateway/keys`; the key into `PUSH_GATEWAY_KEY`, with
   `PUSH_GATEWAY_URL=http://push-gateway:8090`.
3. Start with `--profile push-gateway` as well.

FCM tokens only work with the Firebase project the app was built for
(ADR 0008). A gateway with its own credentials therefore needs its own
build of the app: create a Firebase project with an Android app for the
package `de.schepel.schplitt`, download its `google-services.json`, and
name it when building the `play` flavor, for example in
`~/.gradle/gradle.properties`:

```properties
schplitt.firebaseConfig=/home/me/.config/schplitt/google-services.json
```

The file holds only IDs, but keep it out of the repository. The
gateway gets the project's service account key from the Firebase
console (Project settings → Service accounts). Builds without
`schplitt.firebaseConfig` receive no notifications.

The `foss` flavor (F-Droid) receives notifications through UnifiedPush
(ADR 0008), without a gateway: users install a distributor app such as
ntfy, and your server sends straight to the address it hands out. Those
addresses must be HTTPS and public. If your users run their own ntfy
server at home, name its host in `UNIFIEDPUSH_ALLOWED_HOSTS`, so your
server may reach it even on a private address.

Users of `foss` can also agree to receive through their phone's Google
services, for example without a distributor app. Your server then sends to
`fcm.googleapis.com`, encrypted and without a Firebase project or gateway.
Mention that in your privacy policy.

## 7. Backups

Back up three things: Schplitt's database, the receipts and the
identity provider's data. `deploy/backup.sh` does all of it with restic,
for the Keycloak and Rauthy examples as well, and `deploy/systemd/` runs it every
night ([vps.md](vps.md), "Backups"). By hand:

```sh
docker compose exec -T db pg_dump -U schplitt -Fc schplitt > schplitt.dump
```

The identity provider is backed up in its own directory:

- Rauthy: copy the volume `schplitt-rauthy_rauthy-data` while Rauthy is
  stopped (`docker compose stop rauthy`, copy, `docker compose start
  rauthy`), and keep its `.env`: without `RAUTHY_ENC_KEY` the data
  cannot be read.
- Keycloak: `docker compose exec -T keycloak-db pg_dump -U keycloak -Fc
  keycloak > keycloak.dump`.

SeaweedFS keeps its index in files that change while it runs; copy its
data directory (`S3_DATA`, or the volume `schplitt_s3-data`) while it is
stopped: `docker compose stop s3`, copy, `docker compose start s3`.
Uploads fail in the meantime. Keep `.env` with the backup, but separately
from the data.

To restore into a fresh installation, put `.env` and SeaweedFS's data
directory back, then the database. `server-db` creates the role the dump
names before it goes in:

```sh
docker compose up -d db
docker compose run --rm server-db
docker compose exec -T db pg_restore -U schplitt -d schplitt --clean --if-exists < schplitt.dump
docker compose up -d
```

## 8. Updates

Migrations only run forward (ADR 0009): an update cannot be undone
without the dump from before it.

```sh
docker compose exec -T db pg_dump -U schplitt -Fc schplitt > schplitt-before-update.dump
git pull
docker compose up -d --build
```

With published images, pull them instead of building:

```sh
docker compose pull
docker compose up -d
```

`deploy/update.sh <version>` does this for a release with the published
images: it checks their signatures, dumps the database, checks out the
release's tag, pins the images by digest in `.env` and starts them.

Update the identity provider in its directory the same way
(`docker compose pull && docker compose up -d`). Keycloak reads its theme
once at start; when `git pull` changed
`deploy/examples/keycloak/themes`, restart it there afterwards:
`docker compose restart keycloak`.

With a version or a `sha-` tag in `.env`, the version only changes when
you change the tag.

Read `server/CHANGELOG.md` before updating; it names new or changed
variables. An update that needs a new secret, such as `SERVER_DB_PASSWORD`,
stops at `docker compose up` with a message naming it until `.env` has it.

### Releases

The server, the web app and the app are released on their own, each with
its own version and changelog (`server/`, `web/` and `app/CHANGELOG.md`).
A server release tags both images with its version, for example
`schplitt:0.1.0`; `0.1` follows the patch releases of 0.1 and `latest`
the newest release. Each server release names the web app it contains. The
releases page of the repository holds the changelog section, the SBOMs
(SPDX) and, for the web app and the app, the files with a signed
`SHA256SUMS`.

Releases are signed with [cosign](https://docs.sigstore.dev/cosign/) and
the key pair whose public half is `deploy/cosign.pub`; the signatures
are not in Sigstore's public transparency log. To check an image before
running it, by its digest from the release notes:

```sh
cosign verify --key deploy/cosign.pub --insecure-ignore-tlog=true \
  ghcr.io/schplitt-app/schplitt@sha256:<digest>
cosign verify-attestation --key deploy/cosign.pub --insecure-ignore-tlog=true \
  --type spdxjson ghcr.io/schplitt-app/schplitt@sha256:<digest>
```

and a downloaded file through its `SHA256SUMS`:

```sh
cosign verify-blob --key deploy/cosign.pub --insecure-ignore-tlog=true \
  --bundle SHA256SUMS.sigstore.json SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
```

`--insecure-ignore-tlog=true` only says that there is no log entry to
check; the signature itself is checked against the key.
