#!/usr/bin/env bash
# PostToolUse hook: format the file Claude just edited with the project's formatter.
set -uo pipefail

file=$(jq -r '.tool_input.file_path // empty')
[ -n "$file" ] && [ -f "$file" ] || exit 0
root="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}"

case "$file" in
  *.rs)
    rustfmt --edition 2024 "$file" ;;
  *.dart)
    dart format "$file" >/dev/null ;;
  "$root"/web/*.ts | "$root"/web/*.js | "$root"/web/*.svelte | "$root"/web/*.json | "$root"/web/*.css | "$root"/web/*.html)
    "$root/web/node_modules/.bin/prettier" --write --log-level warn "$file" ;;
esac
exit 0
