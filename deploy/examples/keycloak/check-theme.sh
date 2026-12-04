#!/usr/bin/env bash
# Checks Schplitt's Keycloak theme (themes/schplitt, ADR 0002) against the
# Keycloak version in compose.yaml. Run it after changing that version:
#
#   deploy/examples/keycloak/check-theme.sh
#
# It lists German texts in which Keycloak says Sie or Ihr but the theme
# has no informal replacement, and replacements for texts Keycloak no
# longer has. Needs podman or docker to read Keycloak's image, and unzip.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
theme="$here/themes/schplitt"
image=$(sed -n 's/^ *image: \(quay.io\/keycloak\/keycloak:.*\)$/\1/p' "$here/compose.yaml" | head -n 1)
version=${image##*:}
runtime=$(command -v podman || command -v docker || true)
if [ -z "$image" ] || [ -z "$runtime" ] || ! command -v unzip >/dev/null; then
	echo "Needs the Keycloak image in compose.yaml next to this script, podman or docker, and unzip." >&2
	exit 2
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$runtime" run --rm --entrypoint cat "$image" \
	"/opt/keycloak/lib/lib/main/org.keycloak.keycloak-themes-$version.jar" >"$work/themes.jar"
(cd "$work" && unzip -q themes.jar 'theme/base/*/messages/messages_de.properties' \
	'theme/base/*/messages/messages_en.properties')

keys() { sed -n 's/^\([^#=][^=]*\)=.*/\1/p' "$1" | sort -u; }
status=0
for kind in login email; do
	upstream="$work/theme/base/$kind/messages/messages_de.properties"
	ours="$theme/$kind/messages/messages_de.properties"
	formal=$({ grep -E '\b(Sie|Ihr|Ihre|Ihren|Ihrem|Ihrer|Ihnen|Ihres)\b' "$upstream" || true; } |
		sed 's/=.*//' | sort -u)
	missing=$(comm -23 <(printf '%s\n' "$formal" | sed '/^$/d') <(keys "$ours"))
	# English has every text Keycloak uses; its German lags behind.
	stale=$(comm -13 <(keys "$work/theme/base/$kind/messages/messages_en.properties") <(keys "$ours"))
	if [ -n "$missing" ]; then
		echo "$kind: Keycloak $version says Sie in these texts; add informal ones to $kind/messages/messages_de.properties:"
		printf '  %s\n' $missing
		status=1
	fi
	if [ -n "$stale" ]; then
		echo "$kind: Keycloak $version no longer has these texts; remove them from $kind/messages/messages_de.properties:"
		printf '  %s\n' $stale
		status=1
	fi
done
[ "$status" -eq 0 ] && echo "The theme covers Keycloak $version."
exit "$status"
