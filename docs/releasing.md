# Releasing

The server, the web app and the app are released on their own, each with
its own version (Semantic Versioning) and changelog (ADR 0010):

| Component | Version in | Changelog | Tag | Workflow |
|---|---|---|---|---|
| Server, push gateway, `deploy/` | `server/Cargo.toml`, `[workspace.package]` | `server/CHANGELOG.md` | `server-v1.2.3` | `images.yaml` |
| Web app | `web/package.json` | `web/CHANGELOG.md` | `web-v1.2.3` | `web.yaml` |
| App | `app/pubspec.yaml`, before the `+` | `app/CHANGELOG.md` | `app-v1.2.3` | `android.yaml` |

## Once: repository settings

The owner does this in the repository's settings on GitHub; the bot has
no rights for it.

1. **Environment.** Under Environments, create `publish`. Under
   "Deployment branches and tags", choose "Selected branches and tags"
   and add the branch `main` and the tags `server-v*`, `web-v*` and
   `app-v*`. Only runs for those reach its secrets, never a pull request.
2. **Secrets of `publish`:**

   | Secret | Content |
   |---|---|
   | `COSIGN_PRIVATE_KEY` | `cosign.key` (see below) |
   | `COSIGN_PASSWORD` | its password |
   | `ANDROID_KEYSTORE` | the release keystore (PKCS12), as `base64 -w0` prints it |
   | `ANDROID_KEYSTORE_PASSWORD` | its password, also the key's |
   | `FIREBASE_CONFIG` | the content of `google-services.json` |
   | `BOT_PRIVATE_KEY` | a private key of the GitHub App schplitt-bot, for Renovate |

   **Variables of `publish`:** `ANDROID_KEY_ALIAS` (the key's alias),
   `ANDROID_CERT_SHA256` (the certificate's SHA-256 fingerprint as
   `keytool -list -v` prints it) and `BOT_APP_ID` (the app's ID).
3. **cosign key pair.** Create it with a strong password (cosign is a
   single binary from <https://github.com/sigstore/cosign/releases>):

   ```sh
   cosign generate-key-pair
   ```

   It writes `cosign.key` (private, encrypted with the password) and
   `cosign.pub`. Keep a backup of `cosign.key` and the password, as for
   the Android keystore, and commit `cosign.pub` as `deploy/cosign.pub`.
4. **Rulesets.** For the branch `main`: require a pull request with one
   approval, the status checks of `ci.yaml` and branches that are up to
   date before merging; block force pushes. Put the owner on the bypass
   list: GitHub doesn't let anyone approve their own pull request, so the
   owner's own ones would stay blocked. For the tags `*-v*`: restrict
   creating, updating and deleting them to the owner (bypass list).
5. **Packages.** After the first push to `main`, set the packages
   `schplitt` and `schplitt-push-gateway` of the organisation to public
   (package settings → Change visibility), so hosts pull them without a
   login.

## A release

1. On a branch, set the version in the component's manifest. For the
   server, run `cargo check` in `server/` afterwards so that `Cargo.lock`
   follows, and `UPDATE_OPENAPI=1 cargo test -p api --test openapi` so
   that `api/openapi.json` names the new version. For the app, also raise
   the version code, the number after the `+` in `app/pubspec.yaml`, by
   one: Android, Google Play and F-Droid take an update only with a
   higher one.
2. In the component's changelog, rename `## [Unreleased]` to
   `## [1.2.3] - YYYY-MM-DD` and add an empty `## [Unreleased]` above it.
3. Open a pull request with the title `chore(<scope>): release 1.2.3` and
   merge it.

   A fix or feature that is to ship at once can carry the release
   instead: steps 1 and 2 become its last commit,
   `chore(<scope>): release 1.2.3`, one per component. Merging it
   (rebase) puts that commit on `main`; tag it as in step 4. The release
   then holds everything under `Unreleased`, not only this pull request.
   Keep it to one such pull request per component at a time: another one
   would have to rebase and take the next version. If it is merged on a
   later day, update the date in the changelog heading first.

   Releasing the server and the web app together, put the web app's
   release commit first. The server's images build the web app from the
   server's tag, and their release notes name the version in
   `web/package.json` there; after the server's commit, they would name
   the web app's previous version.
4. Tag the merged commit on `main` and push the tag:

   ```sh
   git switch main && git pull
   git tag -a server-v1.2.3 -m "Server 1.2.3"
   git push origin server-v1.2.3
   ```

   Create only the tag, not a release on GitHub: the workflow creates
   the release and fails if one exists.
5. Watch the workflow. It checks the tag against manifest and changelog,
   builds, signs, and publishes the release with its notes.

A version with a suffix, such as `0.2.0-rc.1`, is a pre-release: it gets
only its own image tag, not `0.2` or `latest`, and GitHub marks it. Set
the suffix in the manifest and the changelog heading as well. A patch for
an older line, such as 0.1.5 after 0.2.0, moves `0.1` but not `latest`.

## When a release fails

- **Before publishing** (tag, manifest or changelog disagree, build
  error): delete the tag, fix it with a pull request and tag again.
  ```sh
  git push origin :refs/tags/server-v1.2.3 && git tag -d server-v1.2.3
  ```
- **While publishing**: a failed upload removes the release again, so
  "Re-run jobs" can publish once more; image tags are overwritten. A
  release that exists already stops the job: delete it on GitHub first
  (not the tag).
