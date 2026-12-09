#!/usr/bin/env bash
# Downloads SQLite's source, which the Android builds compile, into
# third_party/sqlite/sqlite3.c (pubspec.yaml, "hooks"). Gradle runs it
# before each build; with the right version in place it does nothing and
# needs no network. Not committed: 10 MB that change with every version.
set -euo pipefail

# renovate: datasource=git-tags depName=https://github.com/sqlite/sqlite extractVersion=^version-(?<version>.+)$
SQLITE_VERSION=3.54.1
SQLITE_SHA256=0a9c8e34352dad46006aa82836d5383bff9dc6bc9ce5a60553c05aa30e6ad1f9

cd "$(dirname "$0")/.."
dir=third_party/sqlite
if [[ -f $dir/sqlite3.c && $(cat "$dir/zip.sha256" 2> /dev/null) == "$SQLITE_SHA256" ]]; then
  exit 0
fi

fail() { echo "fetch_sqlite.sh: $*" >&2; exit 1; }
command -v unzip > /dev/null || fail "unzip is missing"

# 3.54.1 is called 3540100 in the file's name.
IFS=. read -r major minor patch <<< "$SQLITE_VERSION"
name=sqlite-amalgamation-$(printf '%d%02d%02d00' "$major" "$minor" "$patch")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# The file lies in a directory named after the year of its release.
for ((year = $(date +%Y); year >= 2026; year--)); do
  curl -fsSL --retry 3 -o "$tmp/sqlite.zip" "https://sqlite.org/$year/$name.zip" && break
done
[[ -f $tmp/sqlite.zip ]] || fail "could not download $name.zip"
echo "$SQLITE_SHA256  $tmp/sqlite.zip" | sha256sum --check --quiet ||
  fail "checksum mismatch: $name.zip"

mkdir -p "$dir"
rm -f "$dir/zip.sha256"
unzip -q -o -j "$tmp/sqlite.zip" "$name/sqlite3.c" -d "$dir"
echo "$SQLITE_SHA256" > "$dir/zip.sha256"
echo "fetched SQLite $SQLITE_VERSION"
