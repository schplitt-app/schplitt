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

## AI agents (ADR 0012)

- **Try the real AI apps.** Registration, consent and the tools were
  tried against Keycloak 26.8.2 with a client ID metadata document of
  our own. Whether Claude's, Gemini's and Le Chat's documents and return
  addresses fit the client policy `ai-apps` shows only with the apps
  against a public server; adjust the domains then.
- **Mark agents in the activity log.** Changes made through `/mcp` look
  like the user's own. A column for the client would need a migration
  and a field in the activity DTOs; waits until users ask who did what.
- **`check-idp` for agents.** `schplitt check-idp` does not yet check
  the provider's metadata for `client_id_metadata_document_supported`
  or the scope `schplitt:agent`.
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
- **App actions and the user's level.** The app actions run in the app
  and do not know the user's own AI level from `/me/ai`; they only
  honour the group's `aiAccess`. Load the level with the profile and
  apply it there too.
- **Open registration spam.** With `AI_APP_REGISTRATION=open` anyone may
  register up to 1000 clients at Keycloak. They reach nothing, but fill
  the limit; a job that deletes registered clients nobody signed in
  with for a while would keep room.
- **Empty `SMTP_FROM` in the Keycloak example.** Keycloak 26.8 refuses
  an empty sender even with e-mail off (compose.dev.yaml sets one for
  that reason); the example's `.env.example` leaves `SMTP_FROM` empty,
  which may fail the realm import for operators without mail. Check and
  give it a default.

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
