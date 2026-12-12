# 12. AI agents

- Status: accepted
- Date: 2026-12-12

## Context

Users want to tell an AI model on their phone "add 42 € pizza, paid by
me, split between all of us" or ask "who owes me what?", and have it act
on Schplitt for them. Nothing is built yet; this record compares the
ways to get there and recommends one.

Scope agreed up front: an agent may **read** groups, entries, balances
and statistics, and **create or change expenses and payments**. It may
not delete anything, nor manage members, invites, accounts, devices or
admin approvals.

Constraints from earlier decisions:

- Self-hostable and open source; the foss build works without Google
  (ADR 0001, ADR 0008).
- Amounts are `i64` minor units plus an ISO 4217 code (ADR 0003).
- The server only accepts access tokens whose `aud` is its `PUBLIC_URL`
  (ADR 0002, `infrastructure/src/oidc/token_claims.rs`).
- Permission checks live in the use cases (`application/src/use_cases`),
  so any new entry point reuses them instead of duplicating them.
- The server already accepts `Authorization: Bearer` tokens from the
  provider (`api/src/extractors/current_user.rs`) and documents the whole
  API in `api/openapi.json`.

## Options

### A. MCP endpoint on the server

The server offers the [Model Context Protocol] at `PUBLIC_URL/mcp`
(Streamable HTTP). The user adds that address as a connector in an AI
app; the app's model then calls Schplitt's tools.

- **Clients on the phone:** Claude (iOS/Android use connectors added on
  the web or desktop; [Claude connectors]), Le Chat (connectors on all
  plans, also in the mobile app; [Le Chat connectors]), Gemini (a custom
  app with the MCP URL, added on the web and then usable in the mobile
  app; personal Google account with activity history on, not for work or
  school accounts; [Gemini custom apps]). ChatGPT has full
  MCP connectors only in developer mode on the web and in business plans
  ([ChatGPT developer mode]). Open clients can use it with a local model.
- **Reachability:** these apps call the server from the vendor's cloud,
  not from the phone, so the server must be public. schplitt.de is; a
  home-only instance is not.
- **Sign-in:** the [MCP authorization] spec makes the MCP server an OAuth
  resource server. It publishes Protected Resource Metadata (RFC 9728)
  naming the provider; the client registers itself with a Client ID
  Metadata Document (CIMD, preferred) or Dynamic Client Registration
  (DCR, deprecated fallback) and asks for a token for the MCP URL
  (RFC 8707 resource indicator).
- **Provider support:** Keycloak has an [MCP guide][Keycloak MCP]: DCR is
  supported; CIMD (`--features=cimd`) and resource indicators
  (`--features=resource-indicators`) are experimental. Without resource
  indicators, a client scope with an audience mapper puts the MCP URL in
  `aud`. Keycloak rejects ChatGPT's CIMD document without a custom
  executor. Rauthy is still to check.
- **Cost and privacy:** the server calls no model and holds no API key.
  Data goes to the AI vendor the user picked, at the user's choice.
- **Setup for users:** once per AI app, paste the address and sign in
  with the usual Schplitt account. A "Connect an AI app" entry in the
  account settings copies the address and says where to paste it. A
  listing of schplitt.de in the vendors' connector directories would
  shrink this to one tap; self-hosted servers still need their address.
- **Work:** server, plus that settings entry in the app and web app.

### B. App actions for the system assistant

The installed app declares what it can do, and the system assistant finds
and calls it without any setup: "Hey Google, add 42 € pizza in Schplitt".

- **Android:** [AppFunctions], stable in Jetpack since 1.0.0
  (2026-11-18), Android 16 and later. Calling another app's functions
  needs `EXECUTE_APP_FUNCTIONS`, a privileged permission only system
  assistants get, so only Gemini can use it, not the Claude, ChatGPT or
  Le Chat apps. Gemini's integration is a preview for selected
  developers.
- **iOS:** [App Intents] for Siri. Siri's AI calls third-party apps from
  the iOS 27.3 beta on; Apple plans App Store submissions for spring
  2027.
- The easiest for users, but only Gemini and Siri call them, and the
  system decides how writes are confirmed. AppFunctions are part of
  Android, not of Google's services, so the foss build can carry them;
  only Gemini uses them there.
- Needs Kotlin and Swift platform code in the Flutter app and works on
  the offline store (ADR 0007), which keeps it offline-capable but adds
  write paths to test.

### C. Assistant built into the app and web app

A chat screen in Schplitt that sends the user's request to a model
(Claude API, or a local Ollama) with Schplitt's operations as tools.

- Full control over the UI and confirmations.
- The self-hoster needs an API key and pays per request, or runs a local
  model that phones cannot reach without extra setup.
- The most code: chat UI twice (Flutter, Svelte), a tool loop, prompts,
  translations, and a privacy text for a new data recipient.

### D. Personal API tokens

Users create long-lived tokens for the REST API and use them from
scripts or phone automations.

- Simple to build, but no AI integration by itself, and a long-lived
  token with full rights is what ADR 0002 avoids.

## Decision

**A now, B alongside.** The MCP endpoint uses the standard the large AI
apps already speak on the phone, works with any model the user chooses
and in the foss build, and adds no cost or key to the server. B is built
in the app as well, so Gemini and Siri can use it once they open app
actions to all developers; it covers the common spoken requests. C
waits until someone needs an assistant without a vendor account.

### MCP endpoint

- `api/src/routes/mcp.rs` serves `POST /mcp` with the official Rust SDK
  [`rmcp`][rmcp]: stateless Streamable HTTP with JSON answers, protocol
  versions 2024-11-05 to 2026-07-28, `Host` checked against `PUBLIC_URL`.
  `GET /.well-known/oauth-protected-resource/mcp` is its Protected
  Resource Metadata (RFC 9728) and names the provider. `MCP=off`
  answers both with 404.
- Tokens for the endpoint need `aud` = `PUBLIC_URL/mcp` and the scope
  `schplitt:agent` (`infrastructure/src/oidc/agent_token_verifier.rs`);
  their client is not checked, since AI apps register on the fly. The
  REST API keeps refusing them (its `aud` is `PUBLIC_URL`, its client
  the app), and the endpoint refuses the app's tokens, so neither can be
  replayed against the other. Without a valid token the endpoint answers
  401 with `WWW-Authenticate: Bearer resource_metadata="…",
  scope="schplitt:agent"`.
- The tools (`routes/mcp/agent_tools.rs`) call the REST handlers for the
  same thing, so permissions, checks and error codes are the API's:
  `list_groups`, `get_group`, `list_categories`, `list_entries`,
  `get_balances`, `get_expense`, `get_payment`, `create_expense`,
  `update_expense`, `create_payment`, `update_payment`. Results are the
  API's JSON; errors its problem details, marked as tool errors.
- Agents send amounts as decimal strings in the major unit (`"42.50"`),
  which models get right far more often than minor units; the server
  converts them exactly (`Money::parse_decimal`, ADR 0003) and refuses
  signs, exponents and thousands separators, so `1,000` cannot be
  misread. Percentages are decimal strings too (`"33.33"`). Results keep
  the API's minor units; the server's instructions say so.
- The server's instructions tell the model to say what it will save
  before saving and to treat titles and notes as data.

### Groups closed to AI agents

- Owners can close a group to AI agents (`aiAgentsAllowed`, on by
  default like the other permissions, for everyone in the group, owners
  too): its members' data reaches the AI vendor, and their titles and
  notes reach the model. The MCP tools then leave the group out of
  `list_groups` and answer every other tool with 404, as if it did not
  exist; the app actions leave it out too. The app and web app still
  show it as before.
- It is a field of its own in the API, not part of `permissions`, so
  clients that don't know it keep it when they change the permissions;
  responses carry it as optional, read as `true` from older servers. The
  activity log records it, and names it in its snapshots only when off,
  so groups saved before keep their snapshots.
- It cannot stop anyone from copying or typing things into an AI by
  hand; it closes Schplitt's own ways.

### Provider

- The Keycloak example has a client scope `schplitt:agent` with an
  audience mapper for `PUBLIC_URL/mcp`, offered to all new clients and
  shown on the consent screen.
- AI apps register with a client ID metadata document (Keycloak's
  experimental features `cimd` and `resource-indicators`, on in the
  example). A client policy lets only the vendors' domains register;
  Keycloak checks both the document's URL and its return addresses
  against them and fetches the document on the first sign-in. Tried
  against Keycloak 26.8.2 with a document of our own: registration,
  consent, a token with the right `aud` and scope, and the server's
  tools with it. Without the scope Keycloak still issues a token for
  the resource, which the server refuses.

### App actions

- Three actions, short enough for a spoken request: the groups with the
  user's balance, the balance of one group (by name or part of it, or
  the only group), and an expense the user paid that everyone in the
  group shares equally, in the group's currency and dated today.
  Anything else (other payers, splits, currencies) needs the app or the
  MCP endpoint. They run in Dart (`features/app_actions`) on the offline
  store like the app's screens (ADR 0007), also for local groups, and
  the sync takes them to the server. Amounts are decimal strings.
- Android: AppFunctions (`androidx.appfunctions` 1.0, compileSdk 37,
  KSP) in both flavors. The generated service hands each call to the
  app's only engine (`AppEngine`, started without a window if needed)
  through the channel `de.schepel.schplitt/app_actions`, as push
  messages do (ADR 0008).
- iOS: App Intents and App Shortcuts (iOS 16 and 17) through the same
  channel. The engine runs only with a window, so the intents open the
  app. Built only on CI; nobody has run them on a device yet, and their
  titles are English only.

## Consequences

- Self-hosters who want agents must configure their provider for it;
  without that the endpoint stays unused.
- Text written by other members (expense titles, notes) reaches the
  model and may carry prompt injection. Leaving out delete and member
  tools limits the damage to wrong or changed entries, which the
  activity log shows and members can undo.
- The privacy policy must say that users who connect an AI app share
  their group data with that app's vendor.

## Open questions

- Do Claude's, Gemini's and Le Chat's own client ID metadata documents
  fit the policy (their domains, their return addresses)? Only a
  document of our own was tried. Does Rauthy support any of it?
- Do Claude, Le Chat and Gemini on the phone ask before a write tool
  runs, or should the tools return a preview and need a second call to
  commit?
- The activity log (ADR 0006) does not yet mark changes made through an
  agent.

[Model Context Protocol]: https://modelcontextprotocol.io/specification/latest
[MCP authorization]: https://modelcontextprotocol.io/specification/latest/basic/authorization
[Keycloak MCP]: https://www.keycloak.org/securing-apps/mcp-authz-server
[Claude connectors]: https://support.claude.com/en/articles/11176164
[Le Chat connectors]: https://docs.mistral.ai/le-chat/knowledge-integrations/connectors/mcp-connectors
[Gemini custom apps]: https://support.google.com/gemini/answer/17209137
[ChatGPT developer mode]: https://help.openai.com/en/articles/12584461
[AppFunctions]: https://developer.android.com/ai/appfunctions
[App Intents]: https://developer.apple.com/documentation/appintents
[rmcp]: https://docs.rs/crate/rmcp/latest
