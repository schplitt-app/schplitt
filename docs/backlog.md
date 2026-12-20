# Backlog

Planned features, and known improvements left for later, mostly review
findings. Each improvement says why it waited. Remove an entry in the
pull request that resolves it.
Limits accepted for good belong in the ADRs, not here.

## Planned features

- **Offline mode in the browser.** The web app needs a network: no
  service worker, no outbox. ADR 0007 decided so on purpose and only the
  app works offline; revise it first. (Thomas)
- **Built-in categories in the group settings.** Show the twelve built-in
  categories under "Categories" next to the group's own, and let a group
  delete them. Today they are the same for every group and cannot be
  changed (ADR 0005, 422 `built_in_category`), so this needs a choice per
  group that the server, the web app and the app's sync all know. Open:
  what happens to expenses that use a deleted one, and how to get it
  back. (Thomas)
- **App information in the settings.** Neither the web app nor the app
  shows its version. Add an "About" topic to the settings of both, with
  what a bug report needs: version and build of the client, version of
  the server, and in the app also the build variant (Play or foss),
  Android or iOS version and device model; in the web app the browser. A
  button copies it all as text, without personal data. The API has no
  endpoint for the server's version yet. The same topic holds:
  - **Licences:** Schplitt's own (AGPL-3.0-or-later for server and web
    app, MPL-2.0 for the app) with a link to the source code, and those
    of the packages and fonts each client ships (for the app see
    "Licence texts in the app" below).
  - **Legal notice and privacy policy:** the operator's links from
    `GET /api/v1/legal-links`, which now stand at the end of the
    settings. Without an address set, the link stays away. The sign-in
    page keeps its links.

  (Thomas)

## Account security (ADR 0002)

- **"Security" instead of "Passkeys" in the account settings.** Rename
  the topic, offer changing the password there and keep managing the
  passkeys (list, add, delete) in it. Passwords stay with the provider;
  Keycloak's `kc_action=UPDATE_PASSWORD` could work like adding a passkey
  does. Accounts without a password, such as those from Google, need a
  thought. (Thomas)
- **Replace Keycloak's account page.** `/realms/schplitt/account/` on the
  sign-in server still has Keycloak's look: our theme covers only sign-in
  and e-mails. Preferred: offer all its functions under "Security" and
  no longer make the page public; otherwise give it Schplitt's design.
  Comes after the entry above. List first what the page offers, and
  replace the link "Manage passkeys", which leads there when the list is
  not available or a passkey went to another account. Other providers
  keep their own page. (Thomas)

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

## AI agents (ADR 0012)

- **Try Gemini.** Registration, consent and the tools were tried
  against Keycloak 26.8.2 with a client ID metadata document of our
  own. Claude, ChatGPT and Le Chat work on schplitt.de and are approved
  by their callbacks alone (2026-12-14). Whether Gemini's document and
  return address fit the client policy `ai-apps` shows only with the
  app against a public server; adjust the domains then. Gemini offers
  custom apps only in the US and in English (December 2026): from
  Germany its connectors page has no way to add one.
- **Approve only what still waits.** A trusted app is approved with an
  unconditional status update right after the server saw it waiting; a
  refusal by the user in the milliseconds between is overwritten. A
  conditional update (`WHERE status = 'pending'`) in the repository
  would close it; waited because the window is tiny and the user can
  refuse again. (code review)
- **Run the iOS app actions.** App Intents and shortcuts are only built
  on CI; try them on an iPhone once there is one, and translate their
  titles and dialogs (they need a strings catalog in the Xcode project).
- **Gemini and the app actions.** Gemini calls AppFunctions only in a
  preview for selected developers; once it is open, try the three
  actions with Gemini and tune their descriptions.
- **F-Droid build with AppFunctions.** The foss build now carries
  `androidx.appfunctions` and KSP output; check that it is still
  reproducible byte for byte (docs/f-droid.md).
- **Keycloak's experimental features.** `cimd` and
  `resource-indicators` may change in a later Keycloak; check the
  realm's client policy after each Keycloak update until they are
  stable.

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
