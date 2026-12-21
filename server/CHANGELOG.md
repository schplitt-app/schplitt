# Changelog: server

All notable changes to the server, the push gateway and their container images are documented in this file.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and it adheres to [Semantic Versioning](https://semver.org). Releases are
tagged `server-v` plus the version (see `docs/releasing.md`).

## [Unreleased]

## [0.1.0-rc.16] - 2026-12-21

### Changed

- The image contains the web app 0.1.0-rc.11: expenses and payments
  open in a dialog whose "Save" stays in view while the form scrolls.
  The server itself is unchanged.
- The Keycloak example and the development stack use Keycloak 26.8.4.

## [0.1.0-rc.15] - 2026-12-21

### Added

- `GET /api/v1/server-info` tells signed-in users the server's version.
- Changing the password and the e-mail address and adding an
  authenticator app at the identity provider (ADR 0002), each once its
  parameters are set: `OIDC_CHANGE_PASSWORD_PARAMS`,
  `OIDC_CHANGE_EMAIL_PARAMS`, `OIDC_ADD_TOTP_PARAMS` (values for Keycloak in
  `deploy/.env.example`). `GET /api/v1/me/sign-in-methods` tells whether
  there is a password and which authenticator apps.
- Accounts of login providers turned on in Keycloak, such as Google, can
  be linked and unlinked (ADR 0002): `GET /api/v1/me/linked-accounts`,
  `DELETE /api/v1/me/linked-accounts/{provider}`. Needs
  `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`, whose service account gets the role
  `view-identity-providers` from the Keycloak example.
- Categories have an icon (`icon`, a key from `api/category-icons.json`);
  `categoryIcons` of a group tells clients so.
- `CATEGORIES_FILE` sets the categories new groups start with
  (`deploy/schplitt-config/README.md`). Compose now mounts
  `deploy/schplitt-config` at `/config`: an installation that copied only
  `compose.yaml` needs that folder, else the server does not start.
- `OIDC_ACCOUNT_URL` names the account page of other providers, such as
  Rauthy, for the settings to link to.
- The Keycloak example lets people change their e-mail address if e-mail
  is set up. Run `docker compose up -d` there to apply the realm.

### Changed

- Categories belong to their group (ADR 0005): there are no built-in
  categories any more. A new group starts with the host's categories in
  its creator's language, and groups rename and delete them like any
  other. The update gives every existing group copies of the twelve
  former built-in ones in its first owner's language (German or English)
  and moves its expenses there, without notifications. Older apps keep
  working: expenses they record with a former built-in category get the
  group's copy.
- The Keycloak example turns Keycloak's own account page off: "Security" in
  Schplitt's settings takes its place. Set the new `OIDC_*_PARAMS` and
  update Schplitt and the app first (docs/self-hosting.md), or signed-in
  people cannot change their password.

### Fixed

- An expense recorded offline in a category that was deleted before the app
  synced is saved without a category instead of being refused (ADR 0007).
- The Keycloak example no longer deletes login providers added in the
  admin console each time `keycloak-config` runs.
- A Web Push message that cannot succeed, such as one the push service
  answers with 400 or 403 or one to a private IP address, is no longer tried
  three more times (ADR 0008).
- Someone taken off an expense is no longer notified of other people's
  edits of it within the same few seconds.
- Refusing an AI app at the very moment the server approves it as a
  vendor's own app is no longer overwritten (ADR 0012).

## [0.1.0-rc.14] - 2026-12-19

### Changed

- The image contains the web app 0.1.0-rc.9, with the account and group
  settings as cards. The server itself is unchanged.

## [0.1.0-rc.13] - 2026-12-19

### Added

- Passkeys (ADR 0002): with `OIDC_ADD_PASSKEY_PARAMS` (Keycloak:
  `kc_action=webauthn-register-passwordless`) people can add a passkey
  from Schplitt. `GET /api/v1/auth/add-passkey` sends the browser to the
  provider, `GET /api/v1/auth-config` names the parameters for the app.
  `GET /api/v1/me/passkeys` lists a user's passkeys at Keycloak (needs
  `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`), and
  `GET /api/v1/auth/delete-passkey` sends the browser there to delete one.
- The Keycloak example offers passkeys on its login page. Run
  `docker compose up -d` there to apply the realm.

## [0.1.0-rc.12] - 2026-12-13

### Changed

- Claude, ChatGPT and Le Chat no longer wait for the user's approval in
  Schplitt after signing in and agreeing at the provider (ADR 0012): AI
  apps whose return addresses are all known callbacks of a vendor's own
  app (asked at Keycloak, so it needs `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`)
  are approved at once, however they registered, or on a later call once
  `MAX_AI_CLIENTS_PER_USER` allows. `TRUSTED_AI_APP_CALLBACKS` lists the
  callbacks (default Claude's, ChatGPT's and Le Chat's; `none` for
  none). Other apps, Gemini included, still wait.

## [0.1.0-rc.11] - 2026-12-13

### Added

- AI apps such as Claude, Gemini, Le Chat or others can use Schplitt for their
  users through the MCP endpoint `POST /mcp` (ADR 0012): reading groups,
  entries and balances, and recording or changing expenses and payments,
  never deleting. It accepts only tokens for `PUBLIC_URL/mcp` with the
  scope `schplitt:agent` and describes itself at
  `/.well-known/oauth-protected-resource/mcp`. `MCP=off` turns it off.
- Any AI app may sign in there, but reaches nothing until the user
  approves it under `/api/v1/me/ai`, which shows its name and where its
  tokens go. Users create agent keys there for clients without OAuth
  (`schplitt_agent_…`, 1 to 365 days, revocable), and set how far their
  agents may go: `none`, `read`, `add` (default), `editOwn` or `editAll`.
- A user has at most 3 approved AI apps and agent keys together
  (`MAX_AI_CLIENTS_PER_USER`); one more gets 409 `too_many_ai_clients`,
  and `GET /api/v1/me/ai` tells the limit (`maxClients`).
- Owners set a limit for the group (`aiAccess` in
  `POST/PATCH /api/v1/groups`, default `add`); the lower one counts,
  and agents never do more than the member may. The activity log records
  the change (`aiAccess` field). Agents' writes are limited to 30 at
  once, then one every 2 minutes per user.
- The activity log marks changes made through an AI app or an agent
  key: `agent` in `GET /api/v1/groups/{id}/activities`, with the app's
  name as the user approved it.
- `schplitt check-idp` also reports what AI apps need: the scope
  `schplitt:agent`, client ID metadata documents and dynamic client
  registration. Missing ones are notes, as the MCP endpoint is optional.
- The Keycloak example has the scope `schplitt:agent` and lets Claude,
  Gemini and Le Chat register with a client ID metadata document, and
  any other AI app with dynamic client registration
  (`AI_APP_REGISTRATION=open`, the default; `vendors` allows only the
  former). Keycloak now runs with its experimental features `cimd` and
  `resource-indicators`, and `schplitt-accounts` may read and manage
  clients (`view-clients`, `manage-clients`) (`deploy/examples/keycloak`,
  docs/self-hosting.md).
- Once a day the server deletes at Keycloak the clients AI apps
  registered themselves that no user connected for 7 days
  (`UNUSED_AI_CLIENT_DAYS`, 0 keeps them), so anonymous registrations do
  not fill Keycloak's limit. Needs `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`.

### Fixed

- The Keycloak example's realm import no longer fails when `SMTP_FROM` is
  empty, as for servers without e-mail: Keycloak refuses an empty sender
  even with e-mail off, so it gets a placeholder then
  (`deploy/examples/keycloak`).

## [0.1.0-rc.10] - 2026-12-11

### Added

- Users can save where they want to be paid back, a PayPal.Me name, an
  IBAN with an optional account holder and a Wero contact
  (`PATCH /api/v1/me`, `paymentDetails`). Current co-members read them
  only on request (`GET …/members/{memberId}/payment-details`), never in
  group data or pulls; they are deleted with the account (ADR 0011)
- A user adds at most 50 receipts an hour (`RECEIPT_UPLOADS_PER_HOUR`,
  0 for no limit); more get 429 `too_many_uploads`.
  `GET /api/v1/receipt-limits` tells the apps the limits for receipts
- Photo receipts (JPEG, PNG) get a thumbnail of at most 256 pixels when
  uploaded, served at `…/receipts/{receiptId}/thumbnail`, so lists of
  receipts no longer load whole photos
- The list of groups (`GET /api/v1/groups`) tells the user's own balance
  in each group (`balance`, in the group's base currency)
- Expenses tell how many receipts they have (`receiptCount`)
- A complete sync pull comes in pages with `limit`, so a large group no
  longer arrives as one response of several megabytes
- Sync pushes can remove a member (`removeMember`), so the app can upload
  a local group from which a placeholder with entries was removed
- `TRUSTED_PROXIES` names the reverse proxies whose `X-Forwarded-For` the
  rate limits believe; requests from other addresses count by their own.
  Set it when the port is bound to a LAN address (`SCHPLITT_BIND`). The
  Keycloak example gets `KEYCLOAK_TRUSTED_PROXIES` likewise

### Changed

- Notifications that the push gateway or a push service could not take
  are sent again after about 15 seconds, one minute and four minutes, so
  a short outage no longer loses them
- Members taken off an expense are notified that it changed, like those
  still on it
- A daily job removes receipt files that a failed upload left behind
  without a receipt, once they are a day old

### Security

- lettre 0.11.26 fixes five advisories (RUSTSEC-2026-0665 to 0669), among
  them header and SMTP command injection through line breaks. The
  server sends mail with fixed headers and addresses from its own
  configuration and accounts

## [0.1.0-rc.9] - 2026-12-09

### Changed

- Web Push messages (UnifiedPush) ask for urgent delivery, so a sleeping
  phone shows them at once, as it does for the app from Google Play

## [0.1.0-rc.8] - 2026-12-08

### Security

- serde_json 1.0.157 fixes two advisories: deserializing a `RawValue`
  from a map skipped its validation, and deeply nested untrusted JSON
  could overflow the stack. sha2 and pin-project-lite move off yanked
  versions

## [0.1.0-rc.7] - 2026-12-06

### Changed

- The Keycloak example's keycloak-config signs in with a service account
  `keycloak-config` and `KEYCLOAK_CONFIG_CLIENT_SECRET` instead of the
  admin's password, so the admin can keep two-factor sign-in for direct
  grants too. New installations get the account at the first start.
  **Before updating** an existing installation, set
  `KEYCLOAK_CONFIG_CLIENT_SECRET` in `deploy/examples/keycloak/.env` and
  create the account once (docs/self-hosting.md, "Keycloak"); otherwise
  keycloak-config stops at the update's end

## [0.1.0-rc.6] - 2026-12-06

### Fixed

- Suggested transfers prefer people who were together in an expense or a
  payment, so nobody is asked to pay someone they may never have met
  (ADR 0003). There are still at most n − 1 transfers for n members
  with a balance; the web app shows them as the server suggests them

- Deleting an account deletes it at Keycloak 26.8.2 again: the Keycloak
  example gives the client `schplitt-accounts` the scope `kc-admin-api`,
  which the admin API now asks for. Existing installations get it with
  the next `docker compose up -d` of the example

## [0.1.0-rc.5] - 2026-12-05

### Added

- New accounts can wait for an admin's approval: `ACCOUNT_APPROVAL=on`
  and `ADMIN_EMAILS` in `deploy/.env`. The admins get a mail per new
  account and approve or decline it in the web app; the user hears by
  mail either way. The server sends this mail itself through `SMTP_*`
  (`docs/self-hosting.md`, ADR 0004)
- `SELF_REGISTRATION=false` in the Keycloak example's `.env` closes
  registration: only the admin creates accounts, and sign-in with Google
  only works for addresses that have one (`docs/self-hosting.md`)

## [0.1.0-rc.4] - 2026-12-05

### Added

- `PRIVACY_POLICY_URL` and `LEGAL_NOTICE_URL` name the operator's privacy
  policy and legal notice; `GET /api/v1/legal-links` tells the web app and
  the app where they are (`docs/self-hosting.md`)

## [0.1.0-rc.3] - 2026-12-05

### Added

- The Keycloak example can offer sign-in with Google: set
  `GOOGLE_SIGN_IN`, `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` in its
  `.env` (`docs/self-hosting.md`)

### Fixed

- The Keycloak theme says "du" in the texts Keycloak 26.8 added, among
  them those for linking an account with another provider

## [0.1.0-rc.2] - 2026-12-05

### Added

- `deploy/backup.sh` backs up the database, receipts, the Keycloak or
  Rauthy example's data and the `.env` files with restic;
  `deploy/systemd/` runs it every night
- `deploy/update.sh <version>` updates to a release: it checks the
  images' signatures, dumps the database and pins the images by digest
- `docs/vps.md` walks through a VPS with Debian 13, Caddy, Keycloak and
  backups
- The Keycloak example limits Keycloak's memory to `KEYCLOAK_MEMORY`
  (default 1536m)

### Changed

- `deploy/compose.yaml` runs PostgreSQL 18.7 and SeaweedFS 4.56
- The project moved to GitHub: images are published as
  `ghcr.io/schplitt-app/schplitt` and
  `ghcr.io/schplitt-app/schplitt-push-gateway`, releases on
  <https://github.com/schplitt-app/schplitt/releases>
- Releases are signed with a new cosign key; `deploy/cosign.pub` holds
  its public half

### Security

- Update curve25519-dalek to 5.1.0 (RUSTSEC-2026-0620); the server's
  builds do not use the affected AVX-512 backend

## [0.1.0-rc.1] - 2026-11-29

### Added

- Project skeleton: Rust server
- The server stores its data in PostgreSQL 18 and applies database
  migrations at startup; `DATABASE_URL` is required
- Apps sign in with OpenID Connect: the API accepts bearer access tokens
  from the identity provider set in `OIDC_ISSUER` (required) and creates
  users on their first request; `GET /api/v1/me` returns the profile
- The web app signs in at the identity provider through the server, which
  keeps a session cookie: sessions end after 7 days without use or 30 days
  after signing in, and signing out also signs out at the provider.
  `PUBLIC_URL` and `OIDC_WEB_CLIENT_SECRET` are required;
  `OIDC_WEB_CLIENT_ID` defaults to `schplitt-web`
- Groups in the API (`/api/v1/groups`): create, rename and delete groups
  with a base currency, add placeholders for people without an account,
  make members owners, remove members or leave a group. Owners decide
  whether members may invite, manage members and edit everyone's entries;
  by default they may
- Invites in the API (`/api/v1/groups/{groupId}/invites`, `/api/v1/invites`):
  members create invite links that last 1 hour to 30 days (one week by
  default), optionally with a maximum number of uses, and revoke them.
  A personal invite lets someone take over a placeholder with its
  expenses. Anyone with a link can look up which group it leads to before
  signing in. A member's links are revoked when they leave or lose the
  right to invite. Looking up and accepting invites is rate limited per
  client address; behind a reverse proxy, set
  `CLIENT_ADDRESS=x-forwarded-for`
- Categories in the API (`/api/v1/groups/{groupId}/categories`): every
  group has twelve built-in categories, which clients show in the user's
  language, and members add their own with names unique in the group.
  Owners, the member who added a category and, unless the group forbids
  editing all entries, every member rename and delete it; expenses of a
  deleted category keep no category
- Expenses in the API (`/api/v1/groups/{groupId}/expenses`): members
  record who paid how much for what, in any currency with an exchange
  rate they enter, and split it equally, by shares, by percent or by
  fixed amounts. Shares always add up exactly, also in the group's base
  currency. Every member records expenses, also those others paid; groups
  that forbid editing all entries let members change only the expenses
  they recorded or paid. Lists come page by page, newest first. Members
  who left still appear in a group while they are part of an expense
- Payments and balances in the API (`/api/v1/groups/{groupId}/payments`,
  `/api/v1/groups/{groupId}/balances`): members record money they gave
  each other, also in foreign currencies, and see who owes whom with
  suggested transfers to settle up. Permissions follow those for
  expenses. Members who leave keep their balance, and payments can still
  settle it
- The server fetches the European Central Bank's reference rates every
  hour. Expenses and payments in a foreign
  currency without an entered rate get the ECB rate of their day;
  `GET /api/v1/exchange-rates` shows that rate before saving.
  `ECB_RATES=off` turns fetching off
- `GET /api/v1/currencies` lists the currencies the server accepts with
  their number of decimals, also without signing in
- Offline sync in the API (`/api/v1/sync/pull`, `/api/v1/sync/push`):
  apps pull a group with the expenses and payments that changed since
  their last pull, and push the expenses, payments, categories and
  placeholders recorded offline, which keep the IDs the app gave them.
  Each pushed change gets the same checks as online and its own result;
  a change sent twice is applied once
- Receipts in the API
  (`/api/v1/groups/{groupId}/expenses/{expenseId}/receipts`): members
  attach photos (JPEG, PNG, HEIC) or PDFs of up to 10 MiB to an expense,
  up to 10 per expense, and every member of the group can view them. The
  server keeps the files in an S3-compatible store such as SeaweedFS;
  `S3_ENDPOINT`, `S3_BUCKET`, `S3_ACCESS_KEY_ID` and `S3_SECRET_ACCESS_KEY`
  are required, `RECEIPT_MAX_BYTES` changes the size limit. Files of
  deleted receipts and expenses are removed within an hour
- Statistics in the API (`/api/v1/groups/{groupId}/statistics`): the
  total of a group's expenses in its base currency, with sums per
  category, per month and per member (what each paid and their share).
  Members narrow it down to a period, a category or one member's shares;
  payments do not count
- `GET /api/v1/groups/{groupId}/entries` lists a group's expenses and
  payments together, newest first and page by page, and filters them by
  text in titles and notes, category, member and period
- Devices in the API (`/api/v1/devices`, `/api/v1/groups/{groupId}/notifications`):
  apps register for push notifications through FCM, APNs or UnifiedPush and
  choose per device whether they hear about new expenses, changed or
  deleted expenses and payments; all are on at first. Members mute a group
  on all of their devices. Users keep up to ten devices; devices not
  registered for 270 days are deleted
- Push notifications: when someone records, changes or deletes an expense
  or payment, the other members it names get a notification on their
  devices within seconds. UnifiedPush devices are reached directly by Web
  Push, with a key the server creates at its first start;
  `GET /api/v1/push-config` tells apps that key and which transports the
  server delivers to. FCM and APNs need a push gateway in
  `PUSH_GATEWAY_URL` (optionally with `PUSH_GATEWAY_KEY`). UnifiedPush
  endpoints in private networks are refused unless their host is listed
  in `UNIFIEDPUSH_ALLOWED_HOSTS`
- Push gateway (`schplitt-push-gateway`): delivers notifications to
  Android through FCM HTTP v1 and to iOS through APNs, with the app's
  credentials. iOS shows a text from the app, which it can replace with
  details. Servers identify themselves with keys from a file
  (`schplitt-push-gateway new-key`); servers without a key are refused
  unless `ALLOW_ANONYMOUS=on`. Each key may send 300 notifications a
  minute, each address without a key 30. See
  `server/crates/push-gateway/README.md`
- Container images (`deploy/Dockerfile`): the server with the web app, and
  the push gateway (target `push-gateway`), each a static binary on
  distroless that runs as a non-root user. `schplitt healthcheck` and
  `schplitt-push-gateway healthcheck` ask the running service's
  `/healthz`, for container healthchecks
- Published container images for linux/amd64 and linux/arm64: every
  commit on `main` publishes `schplitt` and `schplitt-push-gateway` to the
  project's container registry, tagged `main` and `sha-` plus the
  commit's first 12 characters. `SCHPLITT_IMAGE` and `PUSH_GATEWAY_IMAGE`
  in `deploy/.env` select them instead of building on the host
- Self-hosting with Docker Compose (`deploy/compose.yaml`,
  `docs/self-hosting.md`): the server with PostgreSQL and SeaweedFS for
  receipts, settings in `deploy/.env`. The profile `keycloak` adds
  Keycloak with its own database in the same PostgreSQL and the realm,
  which now sends e-mail through the SMTP server in `SMTP_*`; the profile
  `push-gateway` adds the gateway inside the compose network. Data lives
  in volumes or, with `DB_DATA` and `S3_DATA`, in host directories. Behind
  the reverse proxy the server takes client addresses from
  `X-Forwarded-For` by default. `deploy/Caddyfile.example` shows Caddy in
  front. Ports listen on 127.0.0.1; for a proxy on another machine,
  `SCHPLITT_BIND` and `KEYCLOAK_BIND` set another address
- The API is described by an OpenAPI 3.1 document, served at
  `/api/v1/openapi.json`
- `GET /api/v1/auth-config` tells the app where to sign in: the issuer,
  its client ID and the scopes from `OIDC_APP_SCOPES` (default
  `openid profile email offline_access`)
- `GET /.well-known/assetlinks.json` lets Android open invite links in
  the app for servers that set `ANDROID_APP_CERT_FINGERPRINTS` (and
  `ANDROID_APP_PACKAGE`, default `de.schepel.schplitt`); other servers
  answer 404 instead of the web app's page
- Releases: the server has its own version and changelog. A release tags
  both images with its version (for example `0.1.0`), `0.1` and `latest`,
  signs them with cosign (public key `deploy/cosign.pub`, no public
  transparency log) and attaches an SBOM (SPDX) to each; the project's
  releases page holds the changelog section and the SBOMs. See
  `docs/self-hosting.md` for checking a signature
- Users change their name and default currency with `PATCH /api/v1/me`.
  The identity provider's name is only taken when an account is created;
  later sign-ins no longer overwrite a name changed in Schplitt
- Several members can pay for one expense: `payers` lists each payer
  with the amount they paid (replacing `payerId`), and balances,
  statistics, the member filter and notifications count every payer.
  Existing expenses keep their payer with the full amount
- Activity log: `GET /api/v1/groups/{groupId}/activities` lists who
  changed what in a group and when, newest first and page by page, with
  the state before and after and the fields that changed. It covers
  expenses, payments, members, the group's own categories and the
  group's settings. The database records every change at commit, also
  those made through the sync; the log starts with this version
- Users delete their account with `DELETE /api/v1/me`; `GET
  /api/v1/me/deletion` says beforehand what it does. Their memberships
  stay as placeholders with their name, so balances keep adding up;
  groups where nobody else has an account are deleted. The only owner of
  a group with other members who have an account must make one of them
  owner first. With Keycloak, the server deletes the Keycloak account
  too, through the new client `schplitt-accounts`:
  `KEYCLOAK_ACCOUNTS_CLIENT_SECRET` is required with the `keycloak`
  profile (add it to `deploy/.env`). If Keycloak cannot delete the
  account, nothing is deleted. The activity log shows the deletion as
  `account_deleted`
- Push notifications when someone joins a group through an invite
  (`member_joined`, to every other member) and payment reminders
  (`payment_reminder`): `POST /api/v1/groups/{groupId}/reminders` asks
  one member who pays the user in the settlement, or everyone who pays,
  to settle up; the same person at most once in 24 hours (429
  `reminded_recently`). `GET` lists the user's reminders of the last 24
  hours. Devices have two more settings, `newMembers` and
  `paymentReminders`, which `PUT /api/v1/devices/{id}/notifications` now
  requires
- `POST /api/v1/groups` takes an optional `id` for the group and
  `memberId` for the creator's member, so the app can upload a group it
  made on the device under its own IDs; an ID that exists or existed
  answers 409 `id_taken`
- Keycloak's login pages and e-mails look like Schplitt: its colours,
  font and name, light or dark like the system, and German that says
  "du" like the apps. The `keycloak` profile mounts the theme from
  `deploy/examples/keycloak/themes/schplitt`; after updating, restart Keycloak
  (`docker compose restart keycloak`) so it reads a changed theme
- Keycloak's login page shows Schplitt's logo next to the name and as
  the browser tab's icon; restart Keycloak after updating
- Compose: the server connects to PostgreSQL as `schplitt_server`, a
  role that owns Schplitt's tables but is no superuser. **New secret
  `SERVER_DB_PASSWORD` in `deploy/.env`**; the setup step `server-db`
  creates the role on every `up` and hands it the tables of an existing
  installation. Only that role and the superuser may connect to the
  `schplitt` database, only `keycloak` to Keycloak's. Restoring a backup
  runs `server-db` first (`docs/self-hosting.md`)
- Compose: SeaweedFS's master, volume server and filer, which take no
  login, listen only inside their container; the backend network reaches
  just the S3 gateway
- Limits: a group has at most 500 current members, placeholders
  included, and 50 open invites. Adding a placeholder or joining a full
  group answers 409 `group_full`, creating one more invite 409
  `too_many_invites`
- Invites that expired, were used up or revoked are deleted every hour;
  nothing showed them, and their links answered `invalid_invite` anyway
- The server warns at start when `PUBLIC_URL` uses http for other
  machines than this one: sign-ins and session cookies would cross the
  network unencrypted
- Access tokens must name the server's `PUBLIC_URL` as their audience
  instead of `schplitt-api`: `OIDC_AUDIENCE` defaults to it, and the
  Keycloak example writes it into the tokens. A provider of your own needs
  the same change (ADR 0002)
- The web app's pages come with a Content Security Policy: only the
  app's own scripts run, and no other site may frame it (ADR 0009)
- Signing out at the identity provider ends the web session that began
  there: the server takes OIDC back-channel logouts at
  `POST /api/v1/auth/backchannel-logout`, and the Keycloak example
  registers it. Other browsers of the same user stay signed in (ADR 0002)
- Operators can limit how many groups a user may be in
  (`MAX_GROUPS_PER_USER`, default no limit; creating or joining one more
  answers 409 `too_many_groups`) and how many members with an account a
  group may have (`MAX_GROUP_MEMBERS`, default 100); people without an
  account do not count
- Any identity provider that speaks OIDC works (ADR 0002): tokens may be
  signed with RS256, RS384, RS512, ES256, ES384 or EdDSA; back-channel
  logouts may name only the provider's session; `OIDC_RESOURCE_INDICATOR`
  lets the app ask for the server as a resource (RFC 8707); and
  `schplitt check-idp` tells whether a provider has what Schplitt needs.
  The app's redirect URI is now `de.schepel.schplitt://oauth`; the
  Keycloak example registers it
- Schplitt no longer brings an identity provider (ADR 0002): the profile
  `keycloak` is gone from `deploy/compose.yaml`. `deploy/examples/rauthy`
  and `deploy/examples/keycloak` are Compose projects of their own, each
  with Schplitt's clients set up; Keycloak keeps its theme and now has
  its own PostgreSQL
- Keycloak's e-mails show Schplitt's logo next to its name
  (`deploy/examples/keycloak`); restart Keycloak after updating
- `deploy/examples/rauthy/setup-env.sh` writes Rauthy's `.env` with fresh
  secrets and, with `--switch`, points `deploy/.env` at Rauthy; it takes
  addresses, the bind address and SMTP settings from an earlier Keycloak
  setup
- `deploy/examples/rauthy` sets the clients' URIs, so Rauthy sends people
  back to Schplitt after they register: from the web to `PUBLIC_URL`, from
  the app to `/signed-up`, which leads back into the app
