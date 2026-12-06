#!/usr/bin/env bash
# Generates the Dart API client in packages/schplitt_api from
# ../api/openapi.json with openapi-generator (dart-dio, built_value).
# Needs Java 11 or later. The generator's jar is downloaded once into
# $SCHPLITT_CACHE_DIR (default ~/.cache/schplitt) and checked against
# the SHA-256 below.
set -euo pipefail

VERSION=7.26.0
# Maven Central only publishes SHA-1; this SHA-256 was taken from a
# download whose SHA-1 matched Maven's.
SHA256=1760050094997b9cc790cc1350be095f15da8c08a996b184d3eadc4ccda5e35e

app_dir=$(cd "$(dirname "$0")/.." && pwd)
cache_dir=${SCHPLITT_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/schplitt}
jar=$cache_dir/openapi-generator-cli-$VERSION.jar
out=$app_dir/packages/schplitt_api

if [[ ! -f $jar ]]; then
  mkdir -p "$cache_dir"
  # Maven Central answers 429 when it gets too many requests; curl retries
  # that with growing pauses and honours Retry-After.
  curl -fsSL --retry 5 -o "$jar.part" \
    "https://repo1.maven.org/maven2/org/openapitools/openapi-generator-cli/$VERSION/openapi-generator-cli-$VERSION.jar"
  mv "$jar.part" "$jar"
fi
if ! echo "$SHA256  $jar" | sha256sum --check --quiet; then
  echo "checksum mismatch: $jar" >&2
  exit 1
fi

# Only generated files are replaced; .openapi-generator-ignore and
# hand-written files in the package stay.
rm -rf "$out/lib"
# An enum value `name` would clash with built_value's EnumClass.name, so
# it is called `name_` in Dart; on the wire it stays "name".
java -jar "$jar" generate \
  --input-spec "$app_dir/../api/openapi.json" \
  --generator-name dart-dio \
  --output "$out" \
  --additional-properties=pubName=schplitt_api,pubAuthor=Schplitt,serializationLibrary=built_value \
  --enum-name-mappings=name=name_ \
  --global-property=apiTests=false,modelTests=false,apiDocs=false,modelDocs=false \
  > /dev/null

cd "$out"
dart pub get > /dev/null
dart run build_runner build --delete-conflicting-outputs > /dev/null
dart format lib > /dev/null
echo "generated $out"
