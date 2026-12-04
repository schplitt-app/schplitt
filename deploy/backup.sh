#!/usr/bin/env bash
# Backs up a Schplitt installation with restic (docs/self-hosting.md,
# "Backups"): a dump of the database, SeaweedFS's data, the identity
# provider's data when it runs from deploy/examples (Keycloak: a dump of
# its database; Rauthy: its data directory), and the .env files. Run it as root (it reads Docker's volumes), for example nightly
# from deploy/systemd/schplitt-backup.timer:
#
#   deploy/backup.sh
#
# Settings come from the environment or /etc/schplitt/backup.env:
#
#   RESTIC_REPOSITORY      where the backups go, for example
#                          /var/backups/schplitt or sftp:user@host:/path
#   RESTIC_PASSWORD_FILE   the repository's password; keep a copy
#                          elsewhere, without it the backups can't be read
#   KEYCLOAK_DIR           the Keycloak example's directory, if it runs;
#                          default: deploy/examples/keycloak if it has a .env
#   RAUTHY_DIR             the same for Rauthy (deploy/examples/rauthy)
#   KEEP                   restic forget flags; default: 7 daily, 4 weekly,
#                          6 monthly snapshots
#
# SeaweedFS and Rauthy are stopped while their files are read, a few
# seconds on a small installation: uploads and, with Rauthy, sign-ins
# fail meanwhile. Keycloak keeps running.
# Whatever happens, the script starts them again.
set -euo pipefail

deploy=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=/dev/null
[ -r /etc/schplitt/backup.env ] && . /etc/schplitt/backup.env
: "${RESTIC_REPOSITORY:?set RESTIC_REPOSITORY}" "${RESTIC_PASSWORD_FILE:?set RESTIC_PASSWORD_FILE}"
export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE
if [ -z "${KEYCLOAK_DIR:-}" ] && [ -f "$deploy/examples/keycloak/.env" ]; then
  KEYCLOAK_DIR=$deploy/examples/keycloak
fi
if [ -z "${RAUTHY_DIR:-}" ] && [ -f "$deploy/examples/rauthy/.env" ]; then
  RAUTHY_DIR=$deploy/examples/rauthy
fi
read -r -a keep <<< "${KEEP:---keep-daily 7 --keep-weekly 4 --keep-monthly 6}"

fail() { echo "$0: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || fail "run as root: Docker's volumes belong to root"

schplitt() { docker compose -f "$deploy/compose.yaml" "$@"; }
keycloak() { docker compose -f "$KEYCLOAK_DIR/compose.yaml" "$@"; }
rauthy() { docker compose -f "$RAUTHY_DIR/compose.yaml" "$@"; }

# The host directory behind a container's mount, for a named volume as
# well as for a directory in S3_DATA.
mount_source() { # <compose function> <service> <path in the container>
  local id
  id=$("$1" ps -q "$2")
  [ -n "$id" ] || fail "$2 is not running"
  docker inspect -f "{{range .Mounts}}{{if eq .Destination \"$3\"}}{{.Source}}{{end}}{{end}}" "$id"
}

restic cat config > /dev/null ||
  fail "can't open the restic repository $RESTIC_REPOSITORY (see above); a new one is created with: restic init"

# The same directory every night: restic compares a snapshot with the
# last one of the same paths, and forget keeps them per set of paths.
work=/var/tmp/schplitt-backup
rm -rf "$work"
(umask 077 && mkdir "$work")
stopped=()
# Starts every stopped service, even if one fails, and removes the dump
# and the copies of .env.
cleanup() {
  set +e
  local service
  for service in "${stopped[@]}"; do
    if [ "$service" = rauthy ]; then rauthy start rauthy; else schplitt start "$service"; fi ||
      echo "$0: starting $service failed; start it by hand" >&2
  done
  stopped=()
  rm -rf "$work"
  set -e
}
trap cleanup EXIT

# The databases are dumped while they run.
schplitt exec -T db pg_dump -U schplitt -Fc schplitt > "$work/schplitt.dump"
cp "$deploy/.env" "$work/schplitt.env"
if [ -n "${KEYCLOAK_DIR:-}" ]; then
  keycloak exec -T keycloak-db pg_dump -U keycloak -Fc keycloak > "$work/keycloak.dump"
  cp "$KEYCLOAK_DIR/.env" "$work/keycloak.env"
fi
paths=("$work")

s3_data=$(mount_source schplitt s3 /data)
[ -d "$s3_data" ] || fail "SeaweedFS's data directory $s3_data is missing"
paths+=("$s3_data")
if [ -n "${RAUTHY_DIR:-}" ]; then
  rauthy_data=$(mount_source rauthy rauthy /app/data)
  [ -d "$rauthy_data" ] || fail "Rauthy's data directory $rauthy_data is missing"
  cp "$RAUTHY_DIR/.env" "$work/rauthy.env"
  paths+=("$rauthy_data")
fi

# SeaweedFS and Rauthy change their files while they run.
stopped+=(s3)
schplitt stop s3
if [ -n "${RAUTHY_DIR:-}" ]; then
  stopped+=(rauthy)
  rauthy stop rauthy
fi
restic backup --quiet --tag schplitt "${paths[@]}"
cleanup
trap - EXIT

# Grouped by host and tag, so a change of paths (Rauthy added or moved)
# doesn't keep old snapshots for ever.
restic forget --quiet --tag schplitt --group-by host,tags --prune "${keep[@]}"
restic check --quiet
echo "Backup done."
