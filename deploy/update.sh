#!/usr/bin/env bash
# Updates a Schplitt installation that runs the published images to a
# server release (docs/self-hosting.md, "Updates"):
#
#   deploy/update.sh 0.2.0
#
# 1. pulls the release's images and checks them by digest with cosign
#    against deploy/cosign.pub as it is before the update, so a changed
#    key in the new version can't vouch for itself;
# 2. dumps the database, as migrations only run forward (ADR 0009);
# 3. checks out the tag server-v<version> and pins the images in .env by
#    the digests cosign checked;
# 4. starts them and waits until the server is healthy, then updates the
#    identity provider's example too if it runs (deploy/examples/keycloak
#    or rauthy), whose images the release's compose.yaml names.
#
# Run it as the user who owns the checkout, in the group docker. Needs
# git, Docker Compose and cosign 3. SCHPLITT_IMAGE in .env names the
# repository, for example ghcr.io/schplitt-app/schplitt:0.1.0; so does
# PUSH_GATEWAY_IMAGE if the push gateway runs. Dumps go to
# BACKUP_DIR (default /var/backups/schplitt) and are kept.
# Read server/CHANGELOG.md before updating: it names new variables.
set -euo pipefail

deploy=$(cd "$(dirname "$0")" && pwd)
version=${1:-}
fail() { echo "$0: $*" >&2; exit 1; }
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] ||
  fail "usage: $0 <version>, for example $0 0.2.0"
command -v cosign > /dev/null || fail "cosign is missing (docs/self-hosting.md, \"Releases\")"
backups=${BACKUP_DIR:-/var/backups/schplitt}

env_value() { sed -n "s/^$1=//p" "$deploy/.env" | tail -1; }
repository() { local image=${1%@*}; echo "${image%:*}"; }

schplitt_image=$(env_value SCHPLITT_IMAGE)
[ -n "$schplitt_image" ] || fail "SCHPLITT_IMAGE in .env is empty: this installation builds its images; update it with git pull and docker compose up -d --build"
images=(SCHPLITT_IMAGE)
[ -n "$(env_value PUSH_GATEWAY_IMAGE)" ] && images+=(PUSH_GATEWAY_IMAGE)

# 1. The key as it is now.
key=$(mktemp)
trap 'rm -f "$key"' EXIT
cp "$deploy/cosign.pub" "$key"
declare -A pinned
for variable in "${images[@]}"; do
  ref="$(repository "$(env_value "$variable")"):$version"
  echo "Checking $ref"
  docker pull --quiet "$ref" > /dev/null || fail "$ref can't be pulled. Is $version released?"
  digest=$(docker image inspect -f '{{range .RepoDigests}}{{println .}}{{end}}' "$ref" |
    grep -m1 "^$(repository "$ref")@" | cut -d@ -f2) || true
  [ -n "$digest" ] || fail "Docker names no digest for $ref"
  cosign verify --key "$key" --insecure-ignore-tlog=true "$(repository "$ref")@$digest" > /dev/null ||
    fail "$ref is not signed with deploy/cosign.pub. If the release changed the key, check the new one in the release notes and update deploy/cosign.pub by hand first."
  pinned[$variable]="$ref@$digest"
done

# 2. A dump to go back to.
mkdir -p "$backups"
dump="$backups/schplitt-before-$version-$(date +%Y%m%d-%H%M%S).dump"
(umask 077 && docker compose -f "$deploy/compose.yaml" exec -T db pg_dump -U schplitt -Fc schplitt > "$dump")
echo "Database dumped to $dump"

# 3. The release's files and the checked images.
# --force: a tag set again upstream replaces the local one.
git -C "$deploy" fetch --quiet --force origin tag "server-v$version"
git -C "$deploy" -c advice.detachedHead=false checkout --quiet "server-v$version"
for variable in "${!pinned[@]}"; do
  sed -i "s|^$variable=.*|$variable=${pinned[$variable]}|" "$deploy/.env"
  echo "$variable=${pinned[$variable]}"
done

# 4. Start and wait: the server turns healthy once its migrations ran.
# The push gateway only starts with its profile.
profiles=()
[ -n "${pinned[PUSH_GATEWAY_IMAGE]:-}" ] && profiles=(--profile push-gateway)
docker compose -f "$deploy/compose.yaml" "${profiles[@]}" up -d --remove-orphans
id=$(docker compose -f "$deploy/compose.yaml" ps -q schplitt)
for _ in $(seq 60); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' "$id")" = healthy ] && break
  sleep 5
done
[ "$(docker inspect -f '{{.State.Health.Status}}' "$id")" = healthy ] ||
  fail "the server is not healthy after 5 minutes; see: docker compose logs schplitt. The dump to go back to: $dump"
for idp in keycloak rauthy; do
  if [ -f "$deploy/examples/$idp/.env" ]; then
    docker compose -f "$deploy/examples/$idp/compose.yaml" pull --quiet
    docker compose -f "$deploy/examples/$idp/compose.yaml" up -d --remove-orphans
  fi
done
echo "Schplitt $version runs. To go back: docs/self-hosting.md, \"Updates\"."
