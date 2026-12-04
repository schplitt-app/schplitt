#!/usr/bin/env bash
# Assembles the images of deploy/Dockerfile for linux/amd64 and
# linux/arm64 from binaries built beforehand, without a container engine
# (ADR 0010). CI cross-compiles the server and builds the web app, then
# calls
#
#   deploy/assemble-images.sh <bin-dir> <web-dir> <oci-dir>
#
# <bin-dir>/amd64/ and <bin-dir>/arm64/ hold schplitt and
# schplitt-push-gateway, <web-dir> is web/build. The script writes an OCI
# image layout to <oci-dir> with one tag per final stage of the Dockerfile
# ("schplitt" and "push-gateway"), each an index of both platforms, which
# `regctl image copy` then pushes to a registry. The tags "base-*" hold
# the base images the two are built on.
#
# The base image, files, environment, ports and entry point come from those
# stages of the Dockerfile, so the published images match a local build.
# Any other instruction there stops the script: teach it here first.
#
# Needs regctl and GNU tar. File and image times are SOURCE_DATE_EPOCH
# (seconds since 1970), so the same inputs give the same image. IMAGE_SOURCE,
# if set, is the repository's URL: it goes into the label and annotation
# org.opencontainers.image.source, by which a registry such as ghcr.io links
# the image to its repository.
set -euo pipefail

if [ $# -ne 3 ]; then
  echo "usage: $0 <bin-dir> <web-dir> <oci-dir>" >&2
  exit 2
fi
bin_dir=$(realpath "$1")
web_dir=$(realpath "$2")
oci_dir=$(realpath -m "$3")
dockerfile="$(dirname "$(realpath "$0")")/Dockerfile"
stages=(push-gateway schplitt)
arches=(amd64 arm64)

die() {
  echo "$0: $*" >&2
  exit 1
}

[ -n "${SOURCE_DATE_EPOCH:-}" ] || die "SOURCE_DATE_EPOCH is not set"
created=$(date -u -d "@$SOURCE_DATE_EPOCH" +%Y-%m-%dT%H:%M:%SZ)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Prints the instructions of one stage, one per line, without comments and
# with continuation lines joined.
stage_instructions() {
  awk -v want="$1" '
    /^[[:space:]]*#/ { next }
    { line = line $0 }
    /\\$/ { sub(/\\$/, "", line); next }
    {
      sub(/^[[:space:]]+/, "", line)
      if (line != "") {
        n = split(line, w, /[[:space:]]+/)
        if (toupper(w[1]) == "FROM")
          in_stage = (n == 4 && tolower(w[3]) == "as" && w[4] == want)
        if (in_stage) print line
      }
      line = ""
    }' "$dockerfile"
}

# Packs a directory tree into an uncompressed layer tar with fixed owners,
# times and order. Directories get 0755, files 0644 or, if executable,
# 0755, as COPY keeps them from the build stages.
pack_layer() {
  local root=$1 out=$2
  chmod -R u=rwX,go=rX "$root"
  (cd "$root" && find . -mindepth 1 -maxdepth 1 -printf '%P\n') |
    tar --create --file "$out" --directory "$root" --files-from - \
      --sort=name --format=gnu --numeric-owner --owner=0 --group=0 \
      --mtime="@$SOURCE_DATE_EPOCH"
}

mkdir -p "$oci_dir"
for stage in "${stages[@]}"; do
  mapfile -t instructions < <(stage_instructions "$stage")
  [ "${#instructions[@]}" -gt 0 ] || die "no stage \"$stage\" in $dockerfile"

  base=""
  mod_args=()
  layer=0
  for instruction in "${instructions[@]}"; do
    read -r keyword rest <<<"$instruction"
    case "${keyword^^}" in
      FROM)
        # Only a base pinned by digest gives the same image every time.
        [[ $rest =~ ^([^[:space:]]+@sha256:[0-9a-f]{64})[[:space:]] ]] ||
          die "$stage: the base image needs a digest: $instruction"
        base=${BASH_REMATCH[1]}
        ;;
      COPY)
        read -r from src dest extra <<<"$rest"
        [ -z "$extra" ] && [[ $dest == /* && $dest != */ ]] ||
          die "$stage: unsupported COPY: $instruction"
        layer=$((layer + 1))
        case "$from" in
          --from=server)
            # A binary, built once per platform.
            [[ $src =~ ^/out/([A-Za-z0-9_-]+)$ ]] ||
              die "$stage: unsupported COPY from server: $instruction"
            for arch in "${arches[@]}"; do
              root="$work/$stage-$layer-$arch"
              mkdir -p "$root$(dirname "$dest")"
              cp "$bin_dir/$arch/${BASH_REMATCH[1]}" "$root$dest"
              pack_layer "$root" "$root.tar"
              mod_args+=(--layer-add "tar=$root.tar,platform=linux/$arch")
            done
            ;;
          --from=web)
            # The web app's files, the same for every platform.
            [ "$src" = /src/web/build ] ||
              die "$stage: unsupported COPY from web: $instruction"
            root="$work/$stage-$layer"
            mkdir -p "$root$dest"
            cp -R "$web_dir/." "$root$dest/"
            pack_layer "$root" "$root.tar"
            mod_args+=(--layer-add "tar=$root.tar")
            ;;
          *) die "$stage: unsupported COPY: $instruction" ;;
        esac
        ;;
      ENV)
        [[ $rest =~ ^[A-Za-z_][A-Za-z0-9_]*=[^[:space:]\"\'\$]*$ ]] ||
          die "$stage: unsupported ENV: $instruction"
        mod_args+=(--env "$rest")
        ;;
      EXPOSE)
        [[ $rest =~ ^[0-9]+$ ]] || die "$stage: unsupported EXPOSE: $instruction"
        mod_args+=(--expose-add "$rest/tcp")
        ;;
      ENTRYPOINT)
        [[ $rest == \[*\] ]] || die "$stage: ENTRYPOINT must be a JSON array: $instruction"
        mod_args+=(--config-entrypoint "$rest")
        ;;
      *) die "$stage: unsupported instruction: $instruction" ;;
    esac
  done

  # The base image's index lists more platforms; keep only ours.
  base_tag="ocidir://$oci_dir:base-$stage"
  platform_args=()
  for arch in "${arches[@]}"; do
    platform_args+=(--platform "linux/$arch")
  done
  regctl index create "$base_tag" --ref "$base" "${platform_args[@]}"
  if [ -n "${IMAGE_SOURCE:-}" ]; then
    mod_args+=(--label "org.opencontainers.image.source=$IMAGE_SOURCE"
      --annotation "org.opencontainers.image.source=$IMAGE_SOURCE")
  fi
  regctl image mod "$base_tag" --create "$stage" \
    "${mod_args[@]}" \
    --config-time "set=$created" \
    --annotation "org.opencontainers.image.created=$created" \
    > /dev/null
  echo "$stage: $(regctl image digest "ocidir://$oci_dir:$stage")"
done
