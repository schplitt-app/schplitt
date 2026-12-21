# 7. Offline and sync

- Status: accepted
- Date: 2026-11-29

## Context

Expenses are often recorded without a network, for example while
travelling, and the server may be unreachable at times. Some people want
to use the app without any server.

## Decision

### Protocol

- Clients generate UUIDv7 IDs. Every synced table has `version` and
  `deleted_at`; an outdated `version` gets 409 `version_conflict` (no
  silent last-write-wins).
- **Push** (`POST /api/v1/sync/push`): 1–100 mutations in order. Each
  `type` names a REST operation and its body is that request, so both
  paths share the same use case and permission checks. Each mutation gets
  `applied` or `failed` with the REST problem; one failure does not stop
  the others.
- Offline mutations: add, change and delete expenses and payments;
  add, rename and delete categories; add placeholders; remove members
  (for uploading a local group from which a placeholder was removed);
  delete receipts.
  Everything else is online only.
- A pushed expense whose category was deleted meanwhile is saved without
  one instead of being refused with `unknown_category`, as the deletion
  would have left it.
- **Idempotency:** applied mutations are stored in `processed_mutations`
  per user; a resent one counts as applied. An advisory lock per mutation
  (own pool of four connections) makes a concurrent resend wait.
  `id_taken` on a creation means it already happened.
- **Pull** (`GET /api/v1/sync/pull?group=…&since=…`): the group, all
  members and categories every time; expenses and payments changed since
  the cursor plus IDs deleted since. Without `since` it is complete
  (`complete: true`). No longer a member or a deleted group: 404.
- **Pages:** with `limit` (1–1000), a complete pull comes in pages of up
  to that many expenses, payments and receipts each, by ID; `nextPage`
  asks for the next one. Every page brings the group and categories and
  ends at the cursor of the first page, so what changes between pages
  comes with the next pull. The client replaces what it stored only after
  the last page. Without `limit`, and for incremental pulls, nothing
  changes, so older apps keep working. Servers before 0.1.0-rc.10 answer
  400 to `limit`; apps then pull whole.
- New fields in responses are optional in the OpenAPI document, so an
  app keeps reading an older server that does not send them.
  `categoryIcons` of a group tells clients that the server takes icons
  and `createGroup` takes `categories`; without it they offer neither.
- **Change log:** triggers on `expenses` and `settlements` write
  `change_log` rows keyed by transaction ID (`xid8`). The next cursor is
  the oldest running transaction (`pg_snapshot_xmin`), so no commit is
  missed; repeats are applied by ID and version. A cursor from the future
  (restored backup) gets a complete pull.

### App

- Drift on SQLite in the private support directory mirrors what pulls
  bring; changes wait in an outbox in order. A sync pushes, refreshes
  currencies and groups, then pulls each group. It runs at sign-in, on
  resume, when the network returns, on pull-to-refresh and after changes;
  runs never overlap.
- A batch ends before a second change to the same object; later changes
  are rebased on the version the first produced. Deleting a category counts
  as a change to its expenses too.
- Rows with pending changes are not overwritten by pulls.
- A refused change becomes a sync issue on the group's page and makes the
  next pull complete. After `version_conflict` the user may reapply it.
- The store remembers its owner (server, issuer, `sub`). Another user
  signing in empties it (then `VACUUM`); signing out warns about unsent
  changes.

### Web

The web app needs a network: no service worker, no outbox. Offline
recording is the app's job.

Reconsidered in December 2026 and kept. The web app computes nothing
itself: balances, filtered lists and statistics come from the server.
Recording offline would need the app's store, outbox and balance rules
again in TypeScript; even reading offline would keep a group's money data
in the browser's storage, which shared computers do not clear.

### Guest mode and local groups

- The app works without a server: groups marked `local` live only on the
  device with placeholders for everyone else, and never sync. The guest
  name is a device setting.
- Signed in, the app shows local and server groups side by side and
  offers to upload local ones. `createGroup` takes client-chosen `id` and
  `memberId`, so IDs stay; the rest is queued as mutations with the
  stored rates. A lost answer is detected by `409 id_taken` plus
  membership.
- A local group starts with the app's default categories (the server's
  default), named in the device's language; the upload sends them with
  `createGroup`, so they keep their IDs. Servers before 0.1.0-rc.15 refuse
  them there; the app then adds them one by one.
- A placeholder removed from a local group stays in its entries, marked
  removed, as on the server; the upload adds it and removes it again
  with `removeMember` after the entries.
- Invites, activity log and reminders are not offered for local groups.

## Consequences

Clients need two endpoints and reuse the REST shapes. A long transaction
anywhere in the database delays pulls but loses nothing. Incremental pulls are not
paged, and `change_log` and `processed_mutations` grow until pruning is
built. Without a network the web app cannot save.
