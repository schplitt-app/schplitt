# Backlog

Known improvements left for later, mostly review findings. Each entry
says why it waited. Remove an entry in the pull request that resolves it.
Limits accepted for good belong in the ADRs, not here.

## Sync (ADR 0007)

- **Paged pulls.** A first pull returns the whole group; for a large group
  that is a few megabytes. Waits until groups get that large.

## Receipts (ADR 0006)

- **Upload rate limit per user.** Size and count limits bound one expense,
  but not how many expenses a member fills. Members are invited people, so
  this waited.
- **Remove files left behind.** After a storage error during an upload,
  the file stays, because an identical upload at the same time may own it.
  A sweep could delete objects without a receipt row that are older than a
  day.

## Statistics (ADR 0006)

- **Read the group once.** `GetStatistics`, like `GetBalances`, loads
  the group with its members for the access check, and the repository
  looks the group up again for its base currency. That is two queries
  per request; it matters only if a statistics page refetches often.

## Push notifications (ADR 0008)

- **A summary that counts.** A group's summary keeps the text of the
  entry that started the bundle; where Android shows only the summary
  (collapsed, on a watch) it reads like one entry. An `InboxStyle` or a
  count needs a translated text from Dart.
- **Tell members a change removed from an expense.** The job sees the
  expense as it is now, so someone taken off the shares is not notified.
  The log would need the members before the change.

- **Retry only what may succeed.** Every `failed` outcome is tried again,
  also those that cannot change: a Web Push endpoint that answers 400 or
  403, or one at a private address. Such a message costs three more
  attempts and warnings. A separate outcome for permanent failures would
  skip them. (code review)
- **Removed members and later edits.** A member taken off an expense is
  added to every change of it in the same five-second window, so an edit
  by someone else right after can notify them too. Matching the note to
  its transaction would need the event's transaction, not the earliest
  per author. (code review)

## Continuous integration (ADR 0010)

- **Licences of the app's dependencies.** CI checks the server's
  (cargo-deny) and the web app's dependencies, not the Flutter
  app's. `flutter pub deps` gives the packages but not their
  licences; a check needs the licence files from the pub cache. The
  `foss` flavour must stay free of Firebase.
- **Drop the ignored advisories.** `server/deny.toml` ignores rsa 0.9
  (RUSTSEC-2023-0071, only through openidconnect 4.1) and the
  unmaintained chrono (RUSTSEC-2026-0543, required by openidconnect and
  object_store) and humantime (RUSTSEC-2026-0542, object_store). None
  affects the server today. Remove each ignore when a release of those
  crates drops the dependency; replacing chrono in our own code alone
  would not clear the advisory.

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

## Dependency updates (ADR 0010)

- **Alpine version in the Dockerfile.** The build stages use
  `node:…-alpine3.24` and `rust:…-alpine3.24`. Renovate keeps the Alpine
  version, so once Docker Hub stops publishing new tags for 3.24, the
  Dockerfile stays behind the workflows and the version check in
  `images.yaml` fails in the Rust or Node.js pull request. Change the
  suffix by hand then. (6e, code review)
- **Built-in Kotlin for Android.** Flutter warns that
  `flutter_image_compress_common` applies the Kotlin Gradle plugin, which
  a future Flutter will refuse to build. `android.builtInKotlin=false` in
  `gradle.properties` (from Flutter's template) keeps it working. Waits
  for a release of the plugin that supports built-in Kotlin; then drop
  the flag.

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
- **Fonts for other scripts in the PDF report.** The app embeds its own
  font, which covers Latin scripts but not, for example, Cyrillic or CJK:
  such names come out empty. A fallback font (`fontFallback`, e.g. Noto)
  would add a few megabytes to the app. The font is variable and the
  `pdf` package draws its default instance only, so the report has no
  bold type either; a static font in two weights would fix both.
- **Removing a placeholder with entries from a local group.** The sync
  protocol cannot upload a removed member, so local groups refuse it
  (ADR 0007). A `removeMember` mutation would lift that.

## Feedback from testers

- **One button for expenses and payments.** The small payment button has
  only an icon, and nobody knows what it does. A single "+" opens the
  expense form, with a switch *Expense | Payment* at the top and a
  sentence on what a payment is. An expense stays one tap away. In the
  app and the web app.
- **No bottom bar inside a group.** *Groups* and *Account* stay on the
  list of groups; inside a group the bar only takes space. On tablets the
  navigation is at the side: show the owner the tablet design before
  building it.
- **Own balance in the list of groups.** Each group shows "You get …",
  "You owe …" or that you are settled up, instead of "Settles in EUR".
  Groups only on this device keep a mark. The app has the data; for the
  web app, the server has to add the balance to the list. No total across
  groups: currencies differ, and debts to different people do not cancel
  out.

## Payment details

- **Say how you want to be paid.** Signed-in users can save, in their
  account, a PayPal.Me name, an IBAN and a phone number or e-mail address
  for Wero, all optional. Whoever owes them money sees these next to the
  suggested transfer, with the open amount and its currency to copy: a
  PayPal.Me link without an amount (a currency fits into the link only
  with an amount), the IBAN and the Wero contact to copy. The user enters
  their PayPal.Me name, or pastes their own PayPal.Me link and the app
  keeps the name; other addresses are refused, as free links could lead
  to fake pages. A preview of the link lets them check it once, as
  Schplitt cannot tell whether the name exists. Visible only to members
  of shared groups, deleted with the account. Needs a decision on storage
  and offline use (ADR) and a change to the privacy policy. Schplitt does
  not move money itself.
