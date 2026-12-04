# 10. CI and releases

- Status: accepted
- Date: 2026-11-29

## Context

Reviewers need independent proof that the checks pass and generated files
are current. Self-hosters need versioned, signed images for amd64 and arm64,
and the app needs signed Android builds. Dependencies are pinned and must
be kept up to date.

## Decision

### Checks

- `ci.yaml` checks every pull request: server (rustfmt, clippy, tests
  against PostgreSQL and SeaweedFS, cargo-deny), web (Prettier, ESLint,
  svelte-check, unit tests, licences, Playwright in Chromium, Firefox and
  WebKit), app (`dart format`, `flutter analyze`, `flutter test`). Jobs
  fail when a generated file differs from what its generator writes.
- `main` requires every check and an up-to-date branch, so the merged
  commit is the checked one.
- Every tool is pinned by version and SHA-256; a `# renovate:` comment and
  `.forgejo/scripts/renovate-checksums.mjs` keep both in step.

### Images

- The server and push gateway are cross-compiled for x86_64 and aarch64
  musl with `cargo-zigbuild`. `deploy/assemble-images.sh` lays them onto
  the distroless base with `regctl`, so no build engine or emulation is
  needed.
- `deploy/Dockerfile` stays the only description: the script reads its
  final stages and refuses unknown instructions.
- Builds are reproducible (commit time, fixed owners, base pinned by
  digest). `main` publishes tags `main` and `sha-<12>`.

### Android builds

- One release key (PKCS12, kept by the owner) signs `foss` and `play`.
  Gradle reads it from `SCHPLITT_KEYSTORE`, `SCHPLITT_KEYSTORE_PASSWORD`
  and `SCHPLITT_KEY_ALIAS`; without them release builds use the debug key.
- `main` builds the foss APK, play APK and play bundle, checks their
  certificate and publishes them with `SHA256SUMS`.
- `versionCode` is the commit time in seconds since 2026-01-01 (UTC).

### Releases

- Server (with push gateway and `deploy/`), web app and app have their own
  SemVer version and `CHANGELOG.md`. A pull request moves `Unreleased` to
  the version; the owner tags `server-v*`, `web-v*` or `app-v*`.
  `.forgejo/scripts/release.sh` stops when tag, manifest and changelog
  disagree.
- Server images get `<version>`, and for final releases also
  `<major>.<minor>` and `latest`.
- SBOMs in SPDX JSON from syft (binaries carry `cargo auditable` data).
- cosign signs with the key pair whose public half is `deploy/cosign.pub`
  (`COSIGN_PRIVATE_KEY`, `COSIGN_PASSWORD`), without the transparency log:
  images by digest with the SBOM as attestation, files through a signed
  `SHA256SUMS`. Verify with `--insecure-ignore-tlog=true`.

### Dependency updates

- Renovate runs daily as a workflow (`renovate.yaml`) as `schplitt-bot`,
  with weekly grouped pull requests per part (Monday), majors one by one,
  security updates at once and a three-day wait for new releases.
- Versions that belong together move together: Rust, Node.js, pnpm,
  Playwright, Flutter, Keycloak. PostgreSQL and Keycloak majors only on
  request.
- Updates are `chore(<part>)`, security updates `fix`. No automerge.

## Consequences

Pull requests prove their checks, and hosts pin signed versions and read
the changelog before updating. Without a transparency log a signature
proves who signed, not when. Losing the Android key forces users to
reinstall. A few update pull requests arrive each week.
