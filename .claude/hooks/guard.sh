#!/usr/bin/env bash
# PreToolUse hook: block writes to secret files and force pushes.
# Exit code 2 blocks the tool call and shows the message to Claude.
set -uo pipefail

input=$(cat)
tool=$(jq -r '.tool_name' <<<"$input")

case "$tool" in
  Edit | Write | MultiEdit | NotebookEdit)
    name=$(basename "$(jq -r '.tool_input.file_path // empty' <<<"$input")")
    if [[ "$name" == .env* && "$name" != ".env.example" ]]; then
      echo "Blocked: $name may contain secrets. Edit .env.example instead and let the user fill in real values." >&2
      exit 2
    fi
    ;;
  Bash)
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
    if grep -Eq 'git[[:space:]]+push.*(--force|--force-with-lease|[[:space:]]-f([[:space:]]|$)|[[:space:]]\+[^[:space:]]+)' <<<"$cmd"; then
      echo "Blocked: force pushes are not allowed. Create a new commit instead." >&2
      exit 2
    fi
    ;;
esac
exit 0
