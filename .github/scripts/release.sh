#!/usr/bin/env bash
# Helpers for the release jobs (ADR 0010). Server, web app and app each
# have their own version and changelog and are released by a tag
# "<component>-v<version>", for example server-v0.1.0:
#
#   release.sh tools                     install cosign and syft
#   release.sh check                     check the tag in GITHUB_REF_NAME and
#                                        write COMPONENT, VERSION and
#                                        PRERELEASE to GITHUB_ENV; the app's
#                                        version code must be a new one
#   release.sh version <component>       print the version in its manifest
#   release.sh notes <component> <version>
#                                        print the version's changelog section
#   release.sh newest <component> [<major>.<minor>]
#                                        print the highest released version
#                                        (of that line), pre-releases left out
#   release.sh check-key                 check that COSIGN_PRIVATE_KEY belongs
#                                        to deploy/cosign.pub
#   release.sh sign-blob <file>          sign a file, writing <file>.sigstore.json
#   release.sh sign-image <ref@digest> <sbom>
#                                        sign an image in its registry and
#                                        attach its SPDX SBOM as an attestation
#   release.sh self-test                sign and verify a file with a
#                                        throwaway key, for pull requests
#   release.sh publish <component> <version> <file>...
#                                        create the GitHub release with the
#                                        changelog section and the files
#
# Signing uses the key pair in COSIGN_PRIVATE_KEY (with COSIGN_PASSWORD) and
# deploy/cosign.pub. Nothing goes to Sigstore's public services: no
# transparency log, no certificate authority.
set -euo pipefail

# The "renovate:" comments tell Renovate where to look for new versions;
# .github/scripts/renovate-checksums.mjs updates the checksums (ADR 0010).
# renovate: datasource=git-tags depName=https://github.com/sigstore/cosign extractVersion=^v(?<version>.+)$
COSIGN_VERSION=3.1.6
COSIGN_SHA256=318a99ade4156a0c4113aa983b46c0a0830fa7896a096c63121ee47b610a94c6
# renovate: datasource=git-tags depName=https://github.com/anchore/syft extractVersion=^v(?<version>.+)$
SYFT_VERSION=1.57.2
SYFT_SHA256=ad92bd3ec1b94a3df01d4d0aec199afa9c42b72e86da436ff5f837914d32706b

# Flags for every cosign call that signs: the key from the environment, and
# neither Sigstore's signing configuration nor its public transparency log.
COSIGN_SIGN=(--key env://COSIGN_PRIVATE_KEY --use-signing-config=false --tlog-upload=false --yes)
# Their signatures carry no log entry, which verification must accept.
COSIGN_VERIFY=(--key deploy/cosign.pub --insecure-ignore-tlog=true)

root=$(git rev-parse --show-toplevel)
cd "$root"

fail() { echo "$*" >&2; exit 1; }

changelog() { echo "$1/CHANGELOG.md"; }

version() {
  case $1 in
    server) sed -n '/^\[workspace.package\]/,/^\[/s/^version = "\(.*\)"$/\1/p' server/Cargo.toml ;;
    web) sed -n 's/^\s*"version": "\(.*\)",$/\1/p' web/package.json | head -1 ;;
    app) sed -n 's/^version: \([^+ ]*\).*$/\1/p' app/pubspec.yaml ;;
    *) fail "Unknown component: $1" ;;
  esac
}

# The app's version code at a commit or tag.
version_code() { git show "$1:app/pubspec.yaml" | sed -n 's/^version: [^+ ]*+\([0-9]\+\)$/\1/p'; }

# Android, Google Play and F-Droid take an update only with a higher code.
check_version_code() {
  local code tag other
  code=$(version_code HEAD)
  [ -n "$code" ] || fail "app/pubspec.yaml has no version code (version: 1.2.3+<code>)."
  git fetch --quiet --depth=1 origin 'refs/tags/app-v*:refs/tags/app-v*'
  for tag in $(git tag --list 'app-v*'); do
    [ "$tag" != "$1" ] || continue
    other=$(version_code "$tag")
    [ "$code" -gt "${other:-0}" ] ||
      fail "$1: the version code $code in app/pubspec.yaml must be higher than $other of $tag."
  done
}

# The section of a version, without its heading, up to the next version.
notes() {
  local file
  file=$(changelog "$1")
  awk -v heading="## [$2]" '
    index($0, heading) == 1 { found = 1; next }
    found && /^## \[/ { exit }
    found && /^\[[^]]+\]: / { exit }
    found { print }
  ' "$file" | sed -e '/./,$!d' | sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}'
}

check() {
  local tag=${GITHUB_REF_NAME:?}
  [[ $tag =~ ^(server|web|app)-v([0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?)$ ]] ||
    fail "$tag is not a release tag such as server-v1.2.3 or app-v1.2.3-rc.1."
  local component=${BASH_REMATCH[1]} version=${BASH_REMATCH[2]} file
  file=$(changelog "$component")
  [ "$(version "$component")" = "$version" ] ||
    fail "$tag: the $component manifest says $(version "$component")."
  grep -Eq "^## \[$(printf '%s' "$version" | sed 's/\./\\./g')\] - [0-9]{4}-[0-9]{2}-[0-9]{2}$" "$file" ||
    fail "$tag: $file has no section \"## [$version] - <date>\"."
  [ -n "$(notes "$component" "$version")" ] || fail "$tag: the section of $version in $file is empty."
  [ "$component" != app ] || check_version_code "$tag"
  local prerelease=false
  [[ $version == *-* ]] && prerelease=true
  echo "Releasing $component $version (pre-release: $prerelease)."
  {
    echo "COMPONENT=$component"
    echo "VERSION=$version"
    echo "PRERELEASE=$prerelease"
  } >> "${GITHUB_ENV:?}"
}

tools() {
  local tmp
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/cosign" \
    "https://github.com/sigstore/cosign/releases/download/v$COSIGN_VERSION/cosign-linux-amd64"
  echo "$COSIGN_SHA256  $tmp/cosign" | sha256sum --check --quiet
  install "$tmp/cosign" /usr/local/bin/cosign
  curl -fsSL -o "$tmp/syft.tar.gz" \
    "https://github.com/anchore/syft/releases/download/v$SYFT_VERSION/syft_${SYFT_VERSION}_linux_amd64.tar.gz"
  echo "$SYFT_SHA256  $tmp/syft.tar.gz" | sha256sum --check --quiet
  tar -xzf "$tmp/syft.tar.gz" -C "$tmp" syft
  install "$tmp/syft" /usr/local/bin/syft
  rm -rf "$tmp"
}

# Reads the release tags from GitHub, as the checkout holds only one
# commit. The tag being released is among them.
newest() {
  local component=$1 line=${2:-}
  local auth="Authorization: Basic $(printf 'x-access-token:%s' "${GITHUB_TOKEN:?}" | base64 -w0)"
  { git -c http.extraHeader="$auth" ls-remote --tags --refs \
      "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY.git" || fail "Reading the tags failed."; } |
    sed -n "s|^.*refs/tags/$component-v\([0-9]*\.[0-9]*\.[0-9]*\)$|\1|p" |
    awk -v line="$line" 'index($0, line) == 1' |
    sort -V | tail -1
}

check_key() {
  [ -n "${COSIGN_PRIVATE_KEY:-}" ] || fail "The secret COSIGN_PRIVATE_KEY is missing."
  [ -n "${COSIGN_PASSWORD:-}" ] || fail "The secret COSIGN_PASSWORD is missing."
  [ -f deploy/cosign.pub ] || fail "deploy/cosign.pub is missing."
  local public
  public=$(cosign public-key --key env://COSIGN_PRIVATE_KEY)
  [ "$public" = "$(cat deploy/cosign.pub)" ] ||
    fail "COSIGN_PRIVATE_KEY does not belong to deploy/cosign.pub."
}

sign_blob() {
  cosign sign-blob "${COSIGN_SIGN[@]}" --bundle "$1.sigstore.json" "$1" > /dev/null
  cosign verify-blob "${COSIGN_VERIFY[@]}" --bundle "$1.sigstore.json" "$1"
}

# Signature and attestation are stored next to the image in its registry;
# cosign takes the registry's credentials from ~/.docker/config.json.
sign_image() {
  local ref=$1 sbom=$2
  [[ $ref == *@sha256:* ]] || fail "Sign images by digest, not by tag: $ref"
  cosign sign "${COSIGN_SIGN[@]}" "$ref"
  cosign attest "${COSIGN_SIGN[@]}" --type spdxjson --predicate "$sbom" "$ref"
  cosign verify "${COSIGN_VERIFY[@]}" "$ref" > /dev/null
  cosign verify-attestation "${COSIGN_VERIFY[@]}" --type spdxjson "$ref" > /dev/null
  echo "Signed $ref"
}

# Pull requests have no access to the key: check the signing flags with a
# throwaway key pair instead, so a cosign update that breaks them fails
# before a release does.
self_test() {
  local tmp
  tmp=$(mktemp -d)
  (
    cd "$tmp"
    export COSIGN_PASSWORD=self-test
    cosign generate-key-pair --output-key-prefix throwaway > /dev/null
    COSIGN_PRIVATE_KEY=$(cat throwaway.key)
    export COSIGN_PRIVATE_KEY
    echo "Schplitt" > blob
    cosign sign-blob "${COSIGN_SIGN[@]}" --bundle blob.sigstore.json blob > /dev/null
    cosign verify-blob --key throwaway.pub --insecure-ignore-tlog=true --bundle blob.sigstore.json blob
    echo "Changed" > blob
    if cosign verify-blob --key throwaway.pub --insecure-ignore-tlog=true \
      --bundle blob.sigstore.json blob 2> /dev/null; then
      fail "cosign accepted a changed file."
    fi
  )
  rm -rf "$tmp"
}

# Writes a JSON string of its input.
json_string() {
  awk 'BEGIN { ORS = ""; print "\"" }
    { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, "\\t"); gsub(/\r/, "")
      if (NR > 1) print "\\n"; print }
    END { print "\"" }'
}

# Calls GitHub's API with the job's token. The token goes in through a
# file descriptor, so that it stays out of the process list and standard
# input is left for a request body (@-).
# GitHub's answer to a failed request goes to standard error.
api() {
  local response status
  response=$(curl -sS --write-out '\n%{http_code}' \
    -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" \
    --config <(printf 'header = "Authorization: Bearer %s"\n' "${GITHUB_TOKEN:?}") "$@") || return
  status=${response##*$'\n'}
  response=${response%$'\n'*}
  if [[ $status != 2* ]]; then
    echo "GitHub answered $status: $response" >&2
    return 1
  fi
  printf '%s' "$response"
}

publish() {
  local component=$1 version=$2
  shift 2
  local title prerelease=false latest=false body url response id upload
  case $component in
    server) title="Server $version" ;;
    web) title="Web app $version" ;;
    app) title="App $version" ;;
    *) fail "Unknown component: $component" ;;
  esac
  [[ $version == *-* ]] && prerelease=true
  # GitHub shows one release as the latest: the newest server release, as
  # it carries the images.
  if [ "$component" = server ] && [ "$prerelease" = false ]; then
    local newest_server
    newest_server=$(newest server) || fail "Reading the release tags failed."
    [ "$newest_server" = "$version" ] && latest=true
  fi
  body=$(notes "$component" "$version")
  if [ -n "${RELEASE_NOTES_EXTRA:-}" ]; then
    body=$(printf '%s\n\n%s' "$body" "$RELEASE_NOTES_EXTRA")
  fi
  url=${GITHUB_API_URL:?}/repos/$GITHUB_REPOSITORY/releases
  response=$(api -X POST -H "Content-Type: application/json" "$url" --data-binary @- <<EOF
{"tag_name": "$component-v$version", "name": "$title", "prerelease": $prerelease,
 "make_latest": "$latest", "body": $(printf '%s\n' "$body" | json_string)}
EOF
  ) || fail "Creating the release failed. Does it exist already? Delete it on GitHub to publish again."
  # The release's own "id" comes before those of its author and assets.
  id=$(printf '%s' "$response" | grep -o '"id": *[0-9]*' | head -1 | grep -o '[0-9]*$')
  upload=$(printf '%s' "$response" | grep -o '"upload_url": *"[^"{]*' | head -1 | sed 's/.*"//')
  [ -n "$id" ] && [ -n "$upload" ] ||
    fail "GitHub's answer holds no release ID or upload URL: $response"
  # A failed upload deletes the release (not the tag), so no half release
  # remains and the job can run again.
  local file
  for file in "$@"; do
    api -X POST -H "Content-Type: application/octet-stream" --data-binary "@$file" \
      "$upload?name=$(basename "$file")" > /dev/null || {
      api -X DELETE "$url/$id" || true
      fail "Uploading $file failed; the release was removed."
    }
  done
  echo "Published $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/releases/tag/$component-v$version"
}

command=${1:-}
shift || true
case $command in
  tools) tools ;;
  check) check ;;
  version) version "$@" ;;
  notes) notes "$@" ;;
  newest) newest "$@" ;;
  check-key) check_key ;;
  sign-blob) sign_blob "$@" ;;
  sign-image) sign_image "$@" ;;
  self-test) self_test ;;
  publish) publish "$@" ;;
  *) fail "usage: $0 tools|check|version|notes|newest|check-key|sign-blob|sign-image|self-test|publish ..." ;;
esac
