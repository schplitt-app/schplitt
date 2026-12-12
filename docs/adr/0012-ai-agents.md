# 12. AI agents

- Status: proposed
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
- The easiest for users, but Google or Apple only: nothing for the foss
  build, and the system decides how writes are confirmed.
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

## Recommendation

**A now, B later.** The MCP endpoint uses the standard the large AI apps
already speak on the phone, works with any model the user chooses and in
the foss build, and adds no cost or key to the server. B follows once
Gemini and Siri open app actions to all developers; its functions offer
the same tools as the MCP endpoint and call the same use cases. C waits
until someone needs an assistant without a vendor account.

Sketch for the implementation plan:

- A module in `server/crates/api` serves `/mcp` and
  `/.well-known/oauth-protected-resource/mcp`, using the official Rust SDK
  [`rmcp`][rmcp] (Streamable HTTP server) if it fits Axum and the
  layering; otherwise the small JSON-RPC subset by hand.
- Tokens for the MCP endpoint need `aud` = `PUBLIC_URL/mcp` and a scope
  such as `schplitt:agent`. The REST API keeps refusing them, and the
  MCP endpoint refuses ordinary app tokens, so neither can be replayed
  against the other.
- Tools call the same use cases as `routes/group.rs`, `routes/entry.rs`,
  `routes/balance.rs`, `routes/expense.rs` and `routes/payment.rs`:
  `list_groups`, `list_entries`, `get_balances`, `get_statistics`,
  `list_currencies`, `create_expense`, `update_expense`,
  `create_payment`, `update_payment`. Members are given by name or ID;
  amounts as decimal strings with a currency, converted exactly to minor
  units on the server (ADR 0003), never as JSON numbers.
- The activity log (ADR 0006) marks changes made through an agent.
- Existing rate limiting applies. `MCP=off` in `.env` switches it off.
- The account settings (app and web) get "Connect an AI app" with the
  address to copy; translations in de and en.
- Apply for the Claude and Gemini connector directories with
  schplitt.de once the endpoint is stable.
- `deploy/examples/keycloak` gets the client scope with its audience
  mapper and, once stable, the CIMD client policy; `schplitt check-idp`
  learns to check them.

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

- Can the token verifier accept a second audience for `/mcp` only,
  without loosening ADR 0002 for the REST API?
- Does Keycloak 26.8 (production) issue MCP tokens for Claude's, Le
  Chat's and Gemini's CIMD documents (or through DCR) with the policy
  from its guide? Does Rauthy?
- Do Claude, Le Chat and Gemini on the phone ask before a write tool
  runs, or should the tools return a preview and need a second call to
  commit?
- Which spec version to target: 2025-11-25 is what Keycloak's guide and
  clients cover today; 2026-07-28 is the latest.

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
