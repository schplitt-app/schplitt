# Backlog

Known improvements left for later, mostly review findings. Each entry
says why it waited. Remove an entry in the pull request that resolves it.
Limits accepted for good belong in the ADRs, not here.

## Push notifications (ADR 0008)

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

- **Drop the ignored advisories.** `server/deny.toml` ignores rsa 0.9
  (RUSTSEC-2023-0071, only through openidconnect 4.1) and the
  unmaintained chrono (RUSTSEC-2026-0543, required by openidconnect and
  object_store). Neither affects the server today. Remove each ignore when a release of those
  crates drops the dependency; replacing chrono in our own code alone
  would not clear the advisory.

## Compose (ADR 0009)

- **Check the proxy firewall on a Docker host.** The guide now filters
  published ports in an nftables table of its own, loaded at boot before
  any container starts. Its syntax is checked, its effect only by
  reasoning: try it once on a host with Docker and a proxy elsewhere.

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

## App

- **Check the German permission texts on iOS.** `de.lproj/InfoPlist.strings`
  holds the camera and photo library texts and is in the Xcode project,
  edited by hand on Linux. Build once on a Mac and check that iOS shows
  them in German.
- **Chinese, Japanese and Korean in the PDF report.** Noto Sans covers
  Latin, Greek and Cyrillic; CJK names still come out empty. Noto Sans
  CJK would add 20 to 30 MB to the app. Waits until someone needs it.
- **Licence texts in the app.** The fonts are under the OFL, which wants
  its text to go along with them; the app has no page listing licences
  of its fonts and packages (`showLicensePage` plus `LicenseRegistry`).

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
