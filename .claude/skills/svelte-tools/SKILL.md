---
name: svelte-tools
description: Look up current Svelte 5 / SvelteKit documentation and check Svelte components with the official autofixer, through Svelte's CLI instead of an MCP server. Use before writing or changing `.svelte` files in `web/`, and when unsure about runes, SvelteKit routing, load functions or adapters.
---

# Svelte tools

The official Svelte MCP package also works as a command line tool, so no
MCP server has to run in every session. Pin the version used here:

```sh
SVELTE="npx -y @sveltejs/mcp@0.1.28"
```

Run it from `web/` or the scratchpad. Quote arguments; in inline code,
escape `$` (runes) from the shell.

## Documentation

1. `$SVELTE list-sections` lists the sections with their use cases. Run it
   once per task and pick every section that fits, not just one.
2. `$SVELTE get-documentation '<section>,<section>'` prints them, by
   title or path, e.g. `'$state,$derived,$effect'` or
   `'kit/routing,kit/load,kit/single-page-apps'` (single quotes keep `$`).

Prefer this over memory: Svelte 5 and SvelteKit change faster than
training data.

## Checking a component

```sh
$SVELTE svelte-autofixer src/lib/features/<feature>/<Component>.svelte --svelte-version <version>
```

- Take the version from `svelte` in `web/package.json`.
- The output lists `issues` and `suggestions`. Fix them and run it again
  while it says `require_another_tool_call_after_fixing: true`.
- Then run `pnpm lint && pnpm check` in `web/` as usual.

## When the MCP server is still worth it

Only for a long session of heavy component work, where calling the tools
directly saves round trips. Turn it on for this machine only, not in the
repository, and restart the session:

```sh
claude mcp add svelte --scope local -- npx -y @sveltejs/mcp@0.1.28
```

Remove it afterwards with `claude mcp remove svelte --scope local`.
