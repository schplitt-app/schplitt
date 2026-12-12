# 10. CI and releases

- Status: accepted
- Date: 2026-12-01

## Context

Reviewers need independent proof that the checks pass and generated files
are current. Self-hosters need versioned, signed images for amd64 and arm64,
and the app needs signed Android builds. Dependencies are pinned and must
be kept up to date. The project lives on GitHub (`schplitt-app/schplitt`),
whose hosted runners are free for public repositories.

## Decision

### Checks

- `ci.yaml` checks every pull request: server (rustfmt, clippy, tests
  against PostgreSQL and SeaweedFS, cargo-deny), web (Prettier, ESLint,
  svelte-check, unit tests, licences, Playwright in Chromium, Firefox and
  WebKit), app (`dart format`, `flutter analyze`, `flutter test`,
  licences from the packages' LICENSE files and no Firebase package). Jobs
  fail when a generated file differs from what its generator writes.
- A pull request runs only the jobs of the parts it changes, found with
  `git diff` against `main` in plain shell; the skipped jobs count as
  passed. A change to `ci.yaml` or `api/openapi.json` runs all of them,
  and so does a failing filter. The end-to-end tests run per browser in
  parallel jobs, gathered into the web app's required check.
- cargo-deny also runs on `main` every morning, so a new advisory shows
  up there rather than failing the next, unrelated pull request.
- `main` requires every check and an up-to-date branch, so the merged
  commit is the checked one.
- Jobs run on GitHub's hosted runners in pinned images. Actions are pinned
  by commit, every downloaded tool by version and SHA-256; a `# renovate:`
  comment and `.github/scripts/renovate-checksums.mjs` keep both in step.
- `actions/cache` keeps downloads. GitHub scopes a pull request's cache
  to its branch, so builds on `main` never restore what a pull request
  wrote, and other pull requests can't use it either.

### Secrets

- Signing keys, the Firebase configuration and the bot's key live in the
  environment `publish`, which only `main` and the release tags reach.
  Pull requests build without them.

### Images

- The server and push gateway are cross-compiled for x86_64 and aarch64
  musl with `cargo-zigbuild`. `deploy/assemble-images.sh` lays them onto
  the distroless base with `regctl`, so no build engine or emulation is
  needed.
- `deploy/Dockerfile` stays the only description: the script reads its
  final stages and refuses unknown instructions.
- Builds are reproducible (commit time, fixed owners, base pinned by
  digest). `main` publishes tags `main` and `sha-<12>` to
  `ghcr.io/schplitt-app/`.

### Android builds

- One release key (PKCS12, kept by the owner) signs `foss` and `play`.
  Gradle reads it from `SCHPLITT_KEYSTORE`, `SCHPLITT_KEYSTORE_PASSWORD`
  and `SCHPLITT_KEY_ALIAS`; without them release builds use the debug key.
- `main` builds the foss APK, play APK and play bundle, checks their
  certificate and keeps them with `SHA256SUMS` as the run's artifact for
  30 days.
- `versionCode` is the number after the `+` in `app/pubspec.yaml`, one
  higher with every release; `release.sh` refuses a tag with an old one.
  It was the commit time before, but F-Droid can only read a number that
  stands in a file.
- The Android builds compile SQLite from its source
  (`app/tool/fetch_sqlite.sh`, pinned by SHA-256, updated by Renovate).
- The foss APK is reproducible: the same commit, paths and Flutter version
  give the same bytes (`docs/f-droid.md`).

### iOS builds

- `ios.yaml` builds the app with `--no-codesign` on GitHub's macOS
  runner, which costs nothing for a public repository. Flutter has the
  same version as elsewhere, from its macOS archive pinned by SHA-256;
  Xcode is the runner image's, chosen by `DEVELOPER_DIR`.
- The iOS project has the flavor `play` (scheme `play`, configurations
  `Debug-play`, `Release-play`, `Profile-play`), because
  `default-flavor: play` in `app/pubspec.yaml` applies to iOS as well and
  Flutter refuses a flavor without a scheme. iOS has no `foss` flavor.
- `main` keeps the unsigned IPA with `SHA256SUMS` as the run's artifact
  for 30 days. Without an Apple developer account it installs on no
  device and is not part of a release; signing, TestFlight and the
  App Store follow once there is one.

### Releases

- Server (with push gateway and `deploy/`), web app and app have their own
  SemVer version and `CHANGELOG.md`. A pull request moves `Unreleased` to
  the version: a release pull request of its own, or the last commit of
  a feature pull request that is to ship at once. The owner tags
  `server-v*`, `web-v*` or `app-v*`.
  `.github/scripts/release.sh` stops when tag, manifest and changelog
  disagree, and creates the GitHub release with the files.
- Server images get `<version>`, and for final releases also
  `<major>.<minor>` and `latest`.
- SBOMs in SPDX JSON from syft (binaries carry `cargo auditable` data).
- cosign signs with the key pair whose public half is `deploy/cosign.pub`
  (`COSIGN_PRIVATE_KEY`, `COSIGN_PASSWORD`), without the transparency log:
  images by digest with the SBOM as attestation, files through a signed
  `SHA256SUMS`. Verify with `--insecure-ignore-tlog=true`.

### Dependency updates

- Renovate runs daily as a workflow (`renovate.yaml`) with the token of
  the GitHub App `schplitt-bot`, so its pull requests start the checks.
  Self-hosted rather than Mend's app, because only that may run the
  checksum script. Weekly grouped pull requests per part (Monday), majors
  one by one, security updates at once and a three-day wait for new
  releases.
- Versions that belong together move together: Rust, Node.js, pnpm,
  Playwright, Flutter, Keycloak. PostgreSQL and Keycloak majors only on
  request.
- Updates are `chore(<part>)`, security updates `fix`. No automerge.

## Consequences

Pull requests prove their checks, and hosts pin signed versions and read
the changelog before updating. CI depends on GitHub; the workflows use
plain shell steps, so moving to another Actions-compatible forge stays
possible. Without a transparency log a signature proves who signed, not
when. Losing the Android key forces users to reinstall. A few update pull
requests arrive each week. The image, web and Android workflows build and
publish in one job, which asks for `contents: write` (images also
`packages: write`) for every event, pull requests of this repository
included, Renovate's too; no build step receives the token. Splitting
publishing into a job of its own was judged not worth an extra job and
passing the builds along.
