# Backlog

Known improvements left for later, mostly review findings. Each entry
says why it waited. Remove an entry in the pull request that resolves it.
Limits accepted for good belong in the ADRs, not here.

## Sync (ADR 0007)

- **Prune `change_log` and `processed_mutations`.** Both grow without
  bound. Pruning needs a rule for cursors older than the log: such a pull
  becomes complete, like one from another history. Waits until the tables
  get large.
- **Paged pulls.** A first pull returns the whole group; for a large group
  that is a few megabytes. Waits until groups get that large.
- **Build `ApplyMutation` from the existing use cases.** It creates the
  use case for each mutation instead of reusing the instances in
  `AppState`, so a new dependency of a use case has to be wired twice.
  Creating them is cheap, so this only matters for upkeep.

## Receipts (ADR 0006)

- **Upload rate limit per user.** Size and count limits bound one expense,
  but not how many expenses a member fills. Members are invited people, so
  this waited.
- **Remove files left behind.** After a storage error during an upload,
  the file stays, because an identical upload at the same time may own it.
  A sweep could delete objects without a receipt row that are older than a
  day.
- **Index for the cleanup job.** `receipts_unpurged_idx` covers every live
  receipt, so the hourly job scans them all. Changing it needs a new
  migration; it only matters with many receipts.
- **Hash uploads off the async threads.** SHA-256 of up to 10 MiB runs on
  a Tokio worker for about 20 ms. `spawn_blocking` would need Tokio in
  `application`, or hashing in the API layer.

## Statistics (ADR 0006)

- **Read the group once.** `GetStatistics`, like `GetBalances`, loads
  the group with its members for the access check, and the repository
  looks the group up again for its base currency. That is two queries
  per request; it matters only if a statistics page refetches often.

- **Forget an unknown member in the app's filters.** The statistics tab
  and the list of entries ignore a chosen member who is not in the
  group's data, but keep the ID, so they would filter by that member
  again if they came back. Members are only marked as left, never
  deleted, so this needs data that disappears in a sync.

## Push notifications (ADR 0008)

- **A summary that counts.** A group's summary keeps the text of the
  entry that started the bundle; where Android shows only the summary
  (collapsed, on a watch) it reads like one entry. An `InboxStyle` or a
  count needs a translated text from Dart.
- **Notification taps that cannot mix up groups.** The notifications'
  `PendingIntent`s differ only in their request code, a hash of the tag;
  two tags with the same hash would share one intent and open the later
  one's group. A unique `Intent` (data URI or identifier) would rule it
  out, but `ACTION_VIEW` with data reaches Flutter's deep links.
- **Retry when the gateway or a push service is down.** Notifications
  are sent at most once, so an outage loses them. A small outbox with a
  few retries would keep them without sending any twice. Waits until
  lost notifications are noticed.
- **Tell members a change removed from an expense.** The job sees the
  expense as it is now, so someone taken off the shares is not notified.
  The log would need the members before the change.
- **Keep the strongest event of a transaction.** `change_log` keeps the
  first row per entry and transaction (`ON CONFLICT DO NOTHING`), so a
  transaction that changed and then deleted an entry would notify
  nobody. No code path writes an entry twice in one transaction today.
  `ON CONFLICT DO UPDATE`, preferring `deleted` and any event over none,
  needs a new migration.

## Push gateway (ADR 0008)

- **Invalid FCM tokens stay.** FCM answers `INVALID_ARGUMENT` both for a
  malformed token and for a faulty message, so the gateway answers
  `failed` and the server keeps the device until it is unseen for 270
  days. Telling the two apart needs FCM's message text.
- **Reload the keys file without a restart.** Adding or blocking a
  server means restarting the gateway; a signal (SIGHUP) could reload
  it. Waits until there are servers of others.

## Container images

- **Cache dependencies in a layer.** The Rust stage copies all of
  `server/` before `cargo build`, so only the cache mounts keep compiled
  dependencies. A builder without them rebuilds everything after any
  change; a manifest-only layer or cargo-chef would help. CI does not
  build with the Dockerfile (ADR 0010), so only hosts building their own
  images gain from it.
- **Readiness with the database.** `/healthz` only says the process
  answers; it does not ask PostgreSQL. Compose does not restart unhealthy
  containers, so a readiness check matters only with an orchestrator that
  acts on it.

## Continuous integration (ADR 0010)

- **Licences of the app's dependencies.** CI checks the server's
  (cargo-deny) and the web app's dependencies, not the Flutter
  app's. `flutter pub deps` gives the packages but not their
  licences; a check needs the licence files from the pub cache. The
  `foss` flavour must stay free of Firebase.
- **Flaky statistics test in Firefox.** `shows where the group’s money
  went` failed once in 232 tests when all four browser projects ran
  under CI's limits, and passed five times alone. Probably the hover
  over the month chart comes too early; CI retries once and reports it
  as flaky. A trace of a failing run would tell.
- **Registry login apart from the owner.** `images.yaml` logs in to the
  registry with the repository owner's name. Should the repository move
  to an organisation, which cannot log in, a variable such as
  `REGISTRY_USER` has to name the account the token belongs to. Waits
  for such a move.
- **Drop the ignored advisories.** `server/deny.toml` ignores rsa 0.9
  (RUSTSEC-2023-0071, only through openidconnect 4.1) and the
  unmaintained chrono (RUSTSEC-2026-0543, required by openidconnect and
  object_store) and humantime (RUSTSEC-2026-0542, object_store). None
  affects the server today. Remove each ignore when a release of those
  crates drops the dependency; replacing chrono in our own code alone
  would not clear the advisory.
- **Test the app's release step in pull requests.** A pull request that
  changes `.github/scripts/release.sh` runs `images.yaml` and `web.yaml`,
  not `android.yaml`, whose pull request builds would not reach the
  release step anyway. A break there shows only at an `app-v` tag; an
  `app-v…-rc.1` pre-release tries it first.
- **Write permissions only where publishing.** `images.yaml`,
  `web.yaml` and `android.yaml` ask for `contents: write` (and images
  for `packages: write`) for every event, so a pull request from a branch
  of this repository, Renovate's included, builds under a token that may
  write releases and packages. No build step receives the token today.
  Split publishing into a job that runs only on push.

## Compose (ADR 0009)

- **Trust forwarded headers only from the proxy.** With `SCHPLITT_BIND`
  on a LAN address, `CLIENT_ADDRESS=x-forwarded-for` and Keycloak's
  `KC_PROXY_HEADERS` rely on a host firewall alone. A list of proxy
  addresses (for the server, and `KC_PROXY_TRUSTED_ADDRESSES` for
  Keycloak) would fail closed instead. Needs a change in the rate
  limiter.
- **Firewall before the containers start.** The guide loads the
  `DOCKER-USER` rules from a unit that starts with `docker.service`; the
  containers may publish their ports a moment earlier. Ordering the unit
  before Docker needs a test of whether dockerd keeps the chain.

## Keycloak (ADR 0002)

- **keycloak-config without the admin's password.** It signs in as
  `admin` with `KEYCLOAK_ADMIN_PASSWORD` through a direct grant, so that
  grant must not ask for the second factor in the master realm
  (docs/self-hosting.md). A confidential client in the master realm with
  a service account (keycloak-config-cli's `client_credentials`) would let
  the admin keep 2FA everywhere and the password leave `.env`. Waits
  because existing installations would need to create that client once
  (`kc.sh bootstrap-admin service`) before an update.

## Keycloak theme (ADR 0002)

- **E-mails not seen in a mail client.** The e-mail frame was checked
  as a rendered preview only; the development stack has no SMTP server.
  Send a verification and a reset mail on staging (Gmail, a phone's mail
  app) before the first release.
- **check-theme.sh by hand.** Nothing runs it when the Keycloak version
  changes; Renovate's Keycloak pull requests only remind of it (ADR 0010).
  A CI step on pull requests that touch `deploy/compose.yaml` could run
  it, but the jobs have no container engine to read Keycloak's image
  with.

## Dependency updates (ADR 0010)

- **Android SDK and Gradle wrapper by hand.** Renovate leaves out the
  Gradle wrapper, the Android packages (`ANDROID_PACKAGES`,
  `ANDROID_BUILD_TOOLS`) and the command-line tools
  (`ANDROID_TOOLS_BUILD`) in `android.yaml`; they follow Flutter's
  template. Its Flutter pull requests remind of them. (6e)
- **Alpine version in the Dockerfile.** The build stages use
  `node:…-alpine3.24` and `rust:…-alpine3.24`. Renovate keeps the Alpine
  version, so once Docker Hub stops publishing new tags for 3.24, the
  Dockerfile stays behind the workflows and the version check in
  `images.yaml` fails in the Rust or Node.js pull request. Change the
  suffix by hand then. (6e, code review)
- **No release notes from GitHub.** Without `RENOVATE_GITHUB_COM_TOKEN`
  Renovate's pull requests lack the release notes of projects on GitHub.
  A GitHub token without permissions would add them. (6e)

## Deleting an account (ADR 0004)

- **Keycloak called inside the transaction.** The deletion holds the
  user's rows and the groups the user owns locked while it asks Keycloak
  (token, then DELETE; up to 10 s each). If Keycloak is slow, other
  members' writes in those groups wait. Fetching the service account's
  token before the transaction and a shorter timeout would shrink the
  window; the all-or-nothing order stays. Rare and short, so it waits.

## Web app

- **Receipt limit from the server.** The web app refuses files over
  10 MiB before sending them, the server's default. A server with another
  `RECEIPT_MAX_BYTES` is not asked: with a higher limit, the browser
  refuses files the server would take; with a lower one, the server
  answers `receipt_too_large` after the upload. An endpoint
  with the server's limits would fix both.
- **Show receipts in the entry list.** Whether an expense has receipts
  shows only in its dialog: the entry list has no receipt count. Adding
  one to the expense response needs a server change.
- **HEIC and PDF previews.** Only JPEG and PNG get a thumbnail; HEIC
  photos the browser could not redraw and PDFs show an icon and are
  downloaded. A PDF viewer in the app (ADR 0006) would show them in place.
- **Small thumbnails.** The 56-pixel tiles of stored photos load the
  whole file, up to 2560 pixels and a few megabytes each, every time an
  expense with photos is opened on a new device. Thumbnails made by the
  server, or by the app on upload, would save data and memory on phones.
- **A consistent snapshot for the export.** The web app loads all entries
  page by page with the list's cursor (date, then ID). If another member
  moves an entry that is not loaded yet to a later date meanwhile, it
  lands before the cursor and is missing from the CSV and the report, so
  their balance row no longer matches the server's balances. Needs a
  second, rare coincidence within the seconds an export takes; a fix
  would compare the sums with the balances and load again, or page by a
  key that edits do not move.

## App

- **SQLite for F-Droid.** `package:sqlite3` downloads prebuilt SQLite
  libraries during the build (checked against SHA-256 sums in the
  package). F-Droid builds everything from source; the `foss` flavor
  will need the hook's user defines to compile SQLite instead, or
  `source: system`. Decide when the F-Droid build is set up.
- **Entry list reloads.** A group's list reloads all its entries after
  every write to expenses, payments or the outbox, in any group. Cheap
  for groups of a few hundred entries; for large groups, watch per group
  or page the list.
- **A refused estimate is lost.** An entry estimated offline that the
  server refuses with `exchange_rate_required` (dated more than six days
  after its latest ECB rate) can only be discarded. Reapplying it with a
  typed rate from the sync issue would keep what was entered. Rare while
  the server fetches rates, so it waited.
- **One notion of "pending".** The entry list and the members tab each
  ask the outbox which IDs of a group wait to be sent. The entry list
  reads it in the same transaction as the entries, so they agree; the
  members tab watches a stream of its own. Sharing one query keeps the
  meaning in one place.
- **Shared form parts.** The expense and payment forms each wire up the
  rate controller, the note field, the "recorded by" line and the error
  text. A shared widget would keep them in step.

- **German permission texts on iOS.** The camera and photo library
  texts in `Info.plist` are English only; German needs an
  `InfoPlist.strings` in `de.lproj`, added to the Xcode project, which
  wants a Mac to check.
- **Check a PDF's size before copying it.** Preparing a receipt copies
  the picked file first and refuses it as too large afterwards; a large
  PDF is copied for nothing. The picker often knows the size up front.
- **Compare category names in NFC.** The app's check for a taken
  category name does not compose names to NFC as the server and the web
  app do, since Dart has no normalisation built in and a package for it
  only matters for decomposed input. Such a name is refused by the server
  later and shows up as a sync issue.
- **Fonts for other scripts in the PDF report.** The app embeds its own
  font, which covers Latin scripts but not, for example, Cyrillic or CJK:
  such names come out empty. A fallback font (`fontFallback`, e.g. Noto)
  would add a few megabytes to the app. The font is variable and the
  `pdf` package draws its default instance only, so the report has no
  bold type either; a static font in two weights would fix both.
- **Signing out crashes debug builds against an `http` provider.**
  `flutter_appauth`'s end session discovers the provider's configuration
  with AppAuth's default connection builder, which refuses `http` despite
  `allowInsecureConnections`, and the app dies in a background task. The
  session is forgotten before that, so the next start is signed out.
  Release builds talk to `https` only. A fix passes the configuration
  instead of the issuer, or skips the end session for `http`.
- **Removing a placeholder with entries from a local group.** The sync
  protocol cannot upload a removed member, so local groups refuse it
  (ADR 0007). A `removeMember` mutation would lift that.

## Hardening

- Write statements do not check the member's role again; the use case
  checks it just before.
- A JWKS and discovery cache shared by token verification and the web
  sign-in.

## Undecided

- Whether Keycloak should decide how long web sessions last. The server
  decides it now (ADR 0002); keeping it that way is the recommendation.
