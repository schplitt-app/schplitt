# Releasing

The server, the web app and the app are released on their own, each with
its own version (Semantic Versioning) and changelog (ADR 0010):

| Component | Version in | Changelog | Tag | Workflow |
|---|---|---|---|---|
| Server, push gateway, `deploy/` | `server/Cargo.toml`, `[workspace.package]` | `server/CHANGELOG.md` | `server-v1.2.3` | `images.yaml` |
| Web app | `web/package.json` | `web/CHANGELOG.md` | `web-v1.2.3` | `web.yaml` |
| App | `app/pubspec.yaml`, before the `+` | `app/CHANGELOG.md` | `app-v1.2.3` | `android.yaml` |

## Once: key and tag protection

The owner does this; the bot account has no rights for it.

1. Create the cosign key pair with a strong password (cosign is a single
   binary from <https://github.com/sigstore/cosign/releases>):

   ```sh
   cosign generate-key-pair
   ```

   It writes `cosign.key` (private, encrypted with the password) and
   `cosign.pub`. Keep a backup of `cosign.key` and the password, as for
   the Android keystore.
2. In the repository's settings under Actions → Secrets, add
   `COSIGN_PRIVATE_KEY` with the content of `cosign.key` and
   `COSIGN_PASSWORD` with its password.
3. Commit `cosign.pub` as `deploy/cosign.pub`.
4. Under Settings → Tags, protect the pattern `*-v*` and allow only the
   owner to push it.

## A release

1. On a branch, set the version in the component's manifest. For the
   server, run `cargo check` in `server/` afterwards so that `Cargo.lock`
   follows, and `UPDATE_OPENAPI=1 cargo test -p api --test openapi` so
   that `api/openapi.json` names the new version. Keep the `+<number>` in `app/pubspec.yaml`; CI sets the
   version code itself.
2. In the component's changelog, rename `## [Unreleased]` to
   `## [1.2.3] - YYYY-MM-DD` and add an empty `## [Unreleased]` above it.
3. Open a pull request with the title `chore(<scope>): release 1.2.3` and
   merge it.
4. Tag the merged commit on `main` and push the tag:

   ```sh
   git switch main && git pull
   git tag -a server-v1.2.3 -m "Server 1.2.3"
   git push origin server-v1.2.3
   ```

   Create only the tag, not a release in Forgejo's interface: the
   workflow creates the release and fails if one exists.
5. Watch the workflow. It checks the tag against manifest and changelog,
   builds, signs, and publishes the release with its notes.

A version with a suffix, such as `0.2.0-rc.1`, is a pre-release: it gets
only its own image tag, not `0.2` or `latest`, and Forgejo marks it. Set
the suffix in the manifest and the changelog heading as well. A patch for
an older line, such as 0.1.5 after 0.2.0, moves `0.1` but not `latest`.

## When a release fails

- **Before publishing** (tag, manifest or changelog disagree, build
  error): delete the tag, fix it with a pull request and tag again.
  ```sh
  git push origin :refs/tags/server-v1.2.3 && git tag -d server-v1.2.3
  ```
- **While publishing**: a failed upload removes the release again. Delete
  what remains before running the job again: for the app the package
  version `schplitt-android/<version>`, as generic packages cannot be
  overwritten; image tags are overwritten.
