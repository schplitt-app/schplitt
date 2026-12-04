# Web (SvelteKit SPA)

- Svelte 5 runes only. Static SPA: `ssr = false`, adapter-static with
  `index.html` fallback; there is no Node server in production.
- Feature folders in `src/lib/features/<feature>/`; the generated API client
  is only used from there, never directly in routes.
- API types come from `src/lib/api/schema.d.ts`, generated from
  `api/openapi.json` with `pnpm api:generate` (skill `api-change`); never
  edit it or write the same types by hand.
- Translations via Paraglide (`messages/de.json`, `messages/en.json`); no
  hard-coded UI text. German is the base locale.
- Current Svelte/SvelteKit docs and the component autofixer come from the
  `svelte-tools` skill (Svelte's CLI, no MCP server).
- Styling with Tailwind CSS 4; colours are the tokens in `src/app.css`
  (`bg-paper`, `text-ink`, `text-gets`/`text-owes` …), which switch for dark
  mode by themselves, so no `dark:` variants and no raw colours. Shared
  controls are the utilities `btn-primary`, `btn-quiet`, `field`,
  `menu-panel`, `menu-item`. Dialogs, menus and other widgets with focus
  handling come from Bits UI; icons from `@lucide/svelte/icons/<name>`.
  Forms open in `shell/FormDialog`, questions before something destructive
  in `shell/ConfirmDialog`. Exceptions: settings (the group's, the
  profile) are pages of their own, where a dialog would add a click; and
  from 1280 px a group's expenses and payments open in `shell/SidePanel`,
  the third column next to the list.
- What the user may do in a group comes from `accessOf(group)`
  (`groups/access.ts`), which mirrors the server's `GroupAccess`; hide
  actions it refuses instead of letting the server answer 403.
- Routes needing a session live in `src/routes/(signed-in)/`; its layout
  shows the sign-in screen instead. Load functions turn API errors into the
  error page with `failLoad`, components show `errorMessage(error)`.
- `resolve()` takes route IDs including the group, e.g.
  `resolve('/(signed-in)/groups/[groupId]', { groupId })`.
- E2E tests (`e2e/*.e2e.ts`) answer the API with `page.route` (helpers in
  `e2e/fake-server.ts`) and must pass in Chromium, Firefox and WebKit.
- The server sends a Content Security Policy (ADR 0009): scripts,
  styles, fonts and requests only from the app's own origin, inline
  scripts only those in the built `index.html`. No CDNs; `pnpm dev`
  sends no policy, so check such changes against the server.
