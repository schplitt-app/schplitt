# Backlog

Planned features, and known improvements left for later, mostly review
findings. Each improvement says why it waited. Remove an entry in the
pull request that resolves it.
Limits accepted for good belong in the ADRs, not here.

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

## Accounts (ADR 0004)

- **Remove unverified Keycloak accounts.** Someone who registers with an
  address that takes no mail (seen on schplitt.de: a domain without MX)
  never confirms it, never gets a token and so never reaches the server
  or the approval page; the user stays in Keycloak for good, and Keycloak
  does not clean up such users itself. A job like the one for unused AI
  clients could delete, through the `schplitt-accounts` service account,
  users with `emailVerified=false` older than a few days. Only with
  Keycloak; other providers keep their own rules. Waits until such
  sign-ups are more than a rare case; until then, delete them by hand in
  the admin console.

## AI agents (ADR 0012)

- **Try Gemini.** Registration, consent and the tools were tried
  against Keycloak 26.8.2 with a client ID metadata document of our
  own. Claude, ChatGPT and Le Chat work on schplitt.de and are approved
  by their callbacks alone (2026-12-14). Whether Gemini's document and
  return address fit the client policy `ai-apps` shows only with the
  app against a public server; adjust the domains then. Gemini offers
  custom apps only in the US and in English (December 2026): from
  Germany its connectors page has no way to add one.
- **Run the iOS app actions.** App Intents and shortcuts are only built
  on CI; try them on an iPhone once there is one, and translate their
  titles and dialogs (they need a strings catalog in the Xcode project).
- **Gemini and the app actions.** Gemini calls AppFunctions only in a
  preview for selected developers; once it is open, try the three
  actions with Gemini and tune their descriptions.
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
