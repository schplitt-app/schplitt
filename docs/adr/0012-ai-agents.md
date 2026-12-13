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
  school accounts; as of December 2026 only in the US and in English, so
  not in Germany; [Gemini custom apps]). ChatGPT has full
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
  executor; ChatGPT then registers itself with DCR, which works with
  open registration (tried on schplitt.de, 2026-12-13), so it waits for
  the user's approval like other self-registered apps. Rauthy is still
  to check.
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
  `schplitt:agent` (`infrastructure/src/oidc/agent_token_verifier.rs`).
  Any client may get them, since AI apps register on the fly; the
  user's approval below decides what reaches data. The REST API keeps
  refusing them (its `aud` is `PUBLIC_URL`, its client the app), and the
  endpoint refuses the app's tokens, so neither can be replayed against
  the other. Without a valid token the endpoint answers 401 with
  `WWW-Authenticate: Bearer resource_metadata="…",
  scope="schplitt:agent"`.
- The tools (`routes/mcp/agent_tools.rs`) first check the approval and
  the access levels below, then call the REST handlers for the same
  thing, so permissions, checks and error codes are the API's:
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

### Approving AI apps

Any AI app may connect, so the user decides which ones get in, in
Schplitt itself, not at the provider, except for the AI vendors' own
apps:

- The first call of an app (by its client ID at the provider) records it
  as pending for the user (`agent_apps`). Its tools then answer 403
  `agent_app_pending` with a message for the model: the user is to
  approve it in Schplitt's settings. `initialize` and `tools/list` work
  meanwhile, so the app can say that. Refused apps get
  `agent_app_rejected`; removed ones are asked about again.
- An app whose every return address, as the provider has them, is a
  known callback of an AI vendor's own app (`TRUSTED_AI_APP_CALLBACKS`;
  by default Claude's `https://claude.ai/api/mcp/auth_callback` and the
  same on `claude.com`, ChatGPT's
  `https://chatgpt.com/connector_platform_oauth_redirect` and addresses
  below `https://chatgpt.com/connector/oauth/`, Le Chat's
  `https://callback.mistral.ai/v1/integrations_auth/oauth2_callback`) is
  approved on that first call instead, however it registered (CIMD or
  DCR), as far as the limit allows; past it, it waits, and gets in on a
  later call once a place is free. The provider sends the code only
  there, so only that vendor's app gets the token, whatever the client
  calls itself or which ID it has. Hosts are not enough: vendors run
  callbacks for third parties too, such as GPT actions under
  `chatgpt.com/aip/…`, and Gemini's per-user callback lives on
  `oauth-redirect.googleusercontent.com`, which Google runs for any
  developer's account linking, so Gemini waits. Nor is a client ID on a
  vendor's host: Keycloak's own registration endpoint
  (`clients-registrations/default`) lets anyone register a client with
  an ID of their choosing, such as `https://claude.ai/x`, returning to
  their own host (tried on 2026-12-13). A provider that does not tell
  the return addresses (no `KEYCLOAK_ACCOUNTS_CLIENT_SECRET`, or not
  Keycloak) lets every app wait. Keycloak keeps CIMD and DCR clients
  with their return addresses, so it tells. Users then agree once, at
  the provider, instead of there and again in Schplitt; approving them
  too was a step without new information, since the origin shown is
  the vendor. A refused trusted app stays refused; one the user removed
  is approved again when it signs in again. The callbacks come from the
  vendors' and integrators' documentation (2026-12-13); a vendor that
  changes its callback makes its app wait until the list follows.
- The settings (`GET/PATCH /me/ai`, `/me/ai/apps/…`) show the app's
  name, which anyone can choose, and its origin: the host of its client
  ID metadata document, or the hosts of the return addresses it
  registered (`infrastructure/src/keycloak/agent_client_directory.rs`,
  Keycloak's admin API with `view-clients`). Only the app's own session
  or token reach these routes, never an agent's, so an agent cannot let
  itself in.
- Clients that cannot sign in with OAuth, such as a local model with
  Ollama, use an agent key the user creates there: `schplitt_agent_` and
  32 random bytes, stored as a SHA-256 hash, with a name and 1 to 365
  days (default 90), revocable. It works only at the MCP endpoint and
  counts as approved; the prefix lets secret scanners find leaked keys.
- A user has at most 3 AI clients at once, approved apps and keys that
  still work together (`MAX_AI_CLIENTS_PER_USER`); approving or creating
  one more gets 409 `too_many_ai_clients`, and the settings tell the
  number (`maxClients`). Pending and refused apps do not count: they
  reach nothing. The limit bounds what one account lets in, not what
  registers at the provider, which happens before anyone signs in.

### Access levels

- Levels `none`, `read`, `add` (also record expenses and payments),
  `editOwn` (also change entries the user recorded or paid, sent or
  received) and `editAll` (also others' entries). Users set one for all
  their agents; owners set one for the group (`aiAccess`, for everyone
  in the group, owners too). Both start at `add`
  (`AgentAccess::DEFAULT`): agents read and record, but change nothing
  until the user and the group allow it, so a wrong or steered agent
  cannot rewrite what is there. The lower one counts, and never more than the member may
  themselves (`CheckAgentAccess`, `GroupAccess::agent_may_change_*`).
- With `none` the group is left out of `list_groups` and every other
  tool answers 404, as if it did not exist. A refused write answers 403
  `agent_access_refused` saying which level holds. The app and web app
  show everything as before.
- The app actions apply the same levels on the device: the group's from
  the pull, the user's from `/me/ai`, asked before each action (at most
  3 seconds) and kept from the last sync otherwise, `add` if never
  read. Without `read` a group is left out; without `add` recording an
  expense is refused (`not_allowed`, on Android `AppFunctionDeniedException`).
- `aiAccess` is a field of its own in the API, not part of
  `permissions`, so clients that don't know it keep it when they change
  the permissions; responses carry it as optional, read as `add` from
  older servers. The activity log records it, and names it in its
  snapshots only when it is not `add`, which older snapshots stand for,
  so existing groups' next save is no news.
- The activity log (ADR 0006) marks changes made through `/mcp` with
  what they came through: the AI app by the name the user approved
  (`Claude (claude.ai)`), or "an agent key". The MCP tools run the
  handler inside `application::acting::through`, a task-local value;
  the expense and payment repositories hand it to the transaction with
  `set_config('schplitt.agent', …, true)`, and a trigger copies it into
  `activities.agent` and `agent_name` when the deferred log rows are
  written at commit. The use cases stay as they are; the price is a
  value that travels implicitly, read in only one place. App actions
  (Gemini, Siri) write through the app's own outbox, as the user, and
  are not marked.
- Writes of a user's agents are rate limited: 30 at once, then one
  every 2 minutes (`UserRateLimiter`), so a runaway agent floods neither
  the group nor its members' notifications. Reading is not limited.
- None of it stops anyone from copying or typing things into an AI by
  hand; it closes Schplitt's own ways.

### Provider

- The Keycloak example has a client scope `schplitt:agent` with an
  audience mapper for `PUBLIC_URL/mcp`, offered to all new clients and
  shown on the consent screen.
- Claude, Gemini and Le Chat register with a client ID metadata document
  (Keycloak's experimental features `cimd` and `resource-indicators`, on
  in the example). A client policy lets only the vendors' domains
  register that way; Keycloak checks both the document's URL and its
  return addresses against them, and has no wildcards. Tried against
  Keycloak 26.8.2 with a document of our own: registration, consent, a
  token with the right `aud` and scope, and the server's tools with it.
  Without the scope Keycloak still issues a token for the resource,
  which the server refuses.
- Other apps register themselves (dynamic client registration, RFC
  7591). Keycloak's policy "Trusted Hosts" lets only listed hosts do
  that and cannot be relaxed further, so `ai-app-registration.sh` deletes
  it (`AI_APP_REGISTRATION=open`, the default) or brings it back
  (`vendors`). The realm file lets anonymous registrations ask for
  `schplitt:agent` alone (not `openid`) and allows up to 1000 of them;
  consent stays required.
- Anyone may register such a client without signing in, so the server
  deletes those nobody connected: once a day it lists the clients apps
  registered themselves (a UUID as client ID, consent required, no
  service account), notes those no user has an app row for
  (`unused_agent_clients`), and deletes them at Keycloak once they stayed
  so for 7 days (`UNUSED_AI_CLIENT_DAYS`, 0 keeps them) and nobody holds
  a session with them. A client a user connects, even only as pending,
  stays; one the user removed goes 7 days later, and its app registers
  again if needed. For this `schplitt-accounts` may also manage clients
  (`manage-clients`), which lets the server change any client of the
  realm; it holds `manage-users` already, which is no less.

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
  tools, the access levels and the rate limit bound the damage to wrong
  or changed entries, which the activity log shows and members can undo.
- Open registration lets anyone create clients at the provider (up to
  the limit); they reach nothing without a user's sign-in, consent and
  approval in Schplitt, and the server deletes them after 7 days. Within
  those days someone can still fill the limit; new apps then cannot
  register until the clients are gone. Users must not approve apps they did not connect
  themselves; the settings say so and show the origin.
- The vendors' own apps get in with the provider's consent alone. Someone
  who gets a user to sign in through an authorization link they started
  for their own account at that vendor (consent phishing) would reach
  the user's data without a second step in Schplitt; the consent screen
  and the vendor's own binding of the flow to its session are the only
  checks then. Accepted for fewer steps (Thomas, 2026-12-13);
  `TRUSTED_AI_APP_CALLBACKS=none` brings the second step back. The
  same holds for a third party's connector published in a vendor's app
  directory: it returns to the same callback and the settings could
  show no more than the vendor either. The approved app
  shows in the settings and the activity log names it.
- The privacy policy must say that users who connect an AI app share
  their group data with that app's vendor.

## Open questions

- Do Claude's, Gemini's and Le Chat's own client ID metadata documents
  fit the policy (their domains, their return addresses)? Only a
  document of our own was tried. Does Rauthy support any of it?
- Do Claude, Le Chat and Gemini on the phone ask before a write tool
  runs, or should the tools return a preview and need a second call to
  commit?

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
