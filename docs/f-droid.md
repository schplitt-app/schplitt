# F-Droid

The `foss` flavor is meant for [F-Droid](https://f-droid.org), which builds
apps from source. It is not submitted yet: F-Droid takes apps that were
developed in public for three months or have proven users. This
repository has been public since December 2026, so March 2027 is the
earliest date.

## What F-Droid asks for

| Rule | Here |
|---|---|
| No Google libraries | Only `play` contains Firebase. `foss` can use the device's Google services, if the user agrees, through a free library (ADR 0008) |
| No prebuilt libraries, except Flutter's engine and Maven artifacts | SQLite is compiled from source (`app/tool/fetch_sqlite.sh`) |
| No dependency list only Google can read | `dependenciesInfo` in `app/android/app/build.gradle.kts` |
| Version name and code in a file | `version:` in `app/pubspec.yaml` |
| Texts and images | `app/fastlane/metadata/android/` |

## The same bytes

F-Droid publishes an app with its developer's signature if its own build
matches the developer's APK. People can then switch between F-Droid and
the APK of a GitHub release without reinstalling. The match needs:

- the Flutter version of `.github/workflows/android.yaml`;
- the paths of that workflow, as Flutter writes some into the compiled
  code: the repository in `/__w/schplitt/schplitt`, Flutter in
  `/ci/flutter/sdk-<version>`, `PUB_CACHE=/ci/flutter/pub-cache` and the
  Android SDK in `/ci/android-sdk`;
- `enable-hcpp: false` in `app/pubspec.yaml`. Flutter turns HCPP on in a
  git checkout of a release, as F-Droid uses it, but not in the archive of
  the same release, which CI uses.

Then `flutter build apk --flavor foss` in `app/` gives the APK of the same
commit, except for the signature. Last checked with 0.1.0-rc.14, the first
with `androidx.appfunctions` and its generated code (ADR 0012).

## Submitting

Open a merge request in
[fdroiddata](https://gitlab.com/fdroid/fdroiddata) with
`metadata/de.schepel.schplitt.yml`, starting from its
`templates/build-flutter.yml`. Particular to this app:

- `subdir: app`, and `tool/fetch_sqlite.sh` in `prebuild`: the build
  itself has no network;
- `Binaries`:
  `https://github.com/schplitt-app/schplitt/releases/download/app-v%v/schplitt-foss.apk`;
- `AllowedAPKSigningKeys`: the release certificate's SHA-256 in lower case
  without colons;
- `UpdateCheckMode: Tags ^app-v[\d.]+$`, which leaves out pre-releases,
  and `UpdateCheckData: app/pubspec.yaml|version:\s.+\+(\d+)|.|version:\s(.+)\+`.

F-Droid's own scanner and build server have not seen the app yet.
