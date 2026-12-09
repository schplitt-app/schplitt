# Schplitt app

The Flutter app for Android and iOS, phones and tablets. Conventions for
working on it are in [CLAUDE.md](CLAUDE.md); decisions in
[docs/adr](../docs/adr) (sign-in: ADR 0002, sync and offline store:
ADR 0007, push: ADR 0008).

## Flavors

| Flavor | For | Push |
|---|---|---|
| `play` (default) | Google Play | FCM |
| `foss` | F-Droid | UnifiedPush; the device's Google services only if the user agrees |

`flutter run` builds `play`; `flutter run --flavor foss` the other. iOS has
no flavors.

## Release builds

Release builds are signed with the debug key unless `SCHPLITT_KEYSTORE`
names a PKCS12 keystore (ADR 0010). Set all three variables together;
with only the first, every build fails, debug builds too:

```sh
export SCHPLITT_KEYSTORE=~/keys/schplitt-release.p12
export SCHPLITT_KEYSTORE_PASSWORD=…   # also the key's password
export SCHPLITT_KEY_ALIAS=schplitt
flutter build apk --flavor foss
flutter build appbundle --flavor play
```

CI builds and signs every commit on `main` and keeps the builds for 30
days as an artifact of the workflow run (`.github/workflows/android.yaml`). Android only
installs an update signed with the same key as the installed app; to
switch between a debug-signed and a release build, uninstall first.

## Running against the development stack

The app needs the server, the web dev server and Keycloak from the
`dev-stack` skill. A phone or emulator reaches them through `adb reverse`,
so the issuer `http://localhost:8180/realms/schplitt` in the tokens stays
the same. The app talks to the server through the web dev server, which
passes `/api` on: tokens name the development `PUBLIC_URL`
`http://localhost:5173` as their audience, and the app sends them only
there (ADR 0002).

```sh
adb reverse tcp:5173 tcp:5173   # web dev server, passes /api to the server
adb reverse tcp:8180 tcp:8180   # Keycloak
flutter run --dart-define=SCHPLITT_SERVER=http://localhost:5173
```

`SCHPLITT_SERVER` only prefills the address on the first screen. Plain
HTTP works only in debug builds.

## Store texts

`fastlane/metadata/android/<locale>/` holds the title and descriptions
for Google Play and F-Droid; [docs/google-play.md](../docs/google-play.md)
has the rest of the Play Console setup,
[docs/f-droid.md](../docs/f-droid.md) what F-Droid needs.

## API client

`packages/schplitt_api` is generated from `../api/openapi.json` by
`tool/generate_api.sh` (openapi-generator, needs Java 11+). Never edit
`packages/schplitt_api/lib` by hand; see the `api-change` skill.

## Offline store

`lib/core/db` holds the Drift tables; `app_database.g.dart` is generated
and committed. After changing a table, regenerate it:

```sh
dart run build_runner build
```

Tests use an in-memory database (`test/helpers/sync_fixtures.dart`).
