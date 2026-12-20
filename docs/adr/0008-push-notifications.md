# 8. Push notifications

- Status: accepted
- Date: 2026-11-29

## Context

Members want to hear when someone records something that concerns them,
joins, or asks for money, without installing an extra app. FCM and APNs
keys belong to whoever publishes the official app, so self-hosted servers
cannot use them directly. The F-Droid build must contain no Google code.

## Decision

### Devices and settings

- The app registers itself with `PUT /api/v1/devices/{deviceId}` (its own
  UUIDv7) at every start and token change; at most ten devices per user,
  one device per token. Transports: `fcm`, `apns`, `apns_sandbox`,
  `unifiedpush` (HTTPS endpoint plus Web Push keys).
- Settings per device, all on at first: new expenses, changed or deleted
  expenses, payments, new members, payment reminders. Members mute a group
  for all their devices (`PUT /api/v1/groups/{groupId}/notifications`).
- Signing out deletes the device. Devices the push service reports gone,
  or unseen for 270 days, are deleted.

### Sending

- A job reads `change_log`, joins from `activities` and new rows of
  `payment_reminders` every five seconds, with a cursor like a sync pull
  (`notification_cursor`). Servers sharing a database take turns through
  an advisory lock.
- Recipients are the users an entry names (payers, shares, sender,
  receiver; for a changed expense also those this author's change took
  off it, which a trigger notes in `removed_participants`), minus whoever made the change, placeholders, members who left
  and those who muted the group. Joins go to all other members.
- The cursor moves before sending, so an event is read once; events
  older than ten minutes are dropped.
- A message that fails is tried again after about 15 seconds, one minute
  and four minutes, then dropped; a retry goes only to a device still
  registered with the same address that still wants it. A Web Push
  message that would fail again (400, 401, 403, 413, a private IP address)
  is dropped at once. The waiting messages live in the server's memory, so a restart loses them. Messages a push service took
  are never sent again; one that timed out may arrive twice, which the
  app shows as one notification, as it tags them per entry.
- Payloads carry only kind and IDs, as strings, e.g.
  `{"type": "expense_created", "groupId": "…", "expenseId": "…"}`. The app
  syncs and writes the text in its own language.

### Payment reminders

`POST /api/v1/groups/{groupId}/reminders` reminds one person (only by a
creditor, 409 `not_remindable`/`nothing_owed`) or everyone who pays in the
settlement. One reminder per sender, person and group in 24 hours (429
`reminded_recently`).

### Push gateway

- `schplitt-push-gateway` (`server/crates/push-gateway`), without a
  database, holds the FCM service account and the APNs key of the official
  app. Servers send `POST {PUSH_GATEWAY_URL}/v1/notifications` (≤ 100 per
  request) with their key as bearer token (`PUSH_GATEWAY_KEY`); results
  are `sent`, `unreachable` or `failed`.
- The operator keeps SHA-256 hashes of server keys in a file
  (`new-key <name>`). `ALLOW_ANONYMOUS=on` admits servers without a key,
  limited per IPv4 address or IPv6 /64. Limits: 300 notifications a minute
  per key, 30 per address.
- APNs messages are alerts with `loc-key` `push.<type>`, since iOS drops
  data-only messages.

### UnifiedPush

- The server sends Web Push itself (RFC 8291, `aes128gcm`), signed with a
  VAPID key it creates once and keeps in `vapid_key`.
  `GET /api/v1/push-config` publishes it.
- Messages are sent with `Urgency: high`, so they reach a sleeping phone,
  like those of the gateway.
- It resolves endpoints itself and connects only to public addresses;
  `UNIFIEDPUSH_ALLOWED_HOSTS` names exceptions. At most 16 messages at
  once, no redirects.

### App

- Two flavors: `play` with Firebase Messaging, `foss` with the UnifiedPush
  connector, each only as a Gradle dependency of its flavor behind the
  channel `de.schepel.schplitt/push`.
- `schplitt.firebaseConfig` names the build's `google-services.json`;
  without it the build has no push. Each Firebase project needs its own
  gateway credentials.
- One Flutter engine owns session, database and sync, also when a message
  starts the app. On a message the app syncs for at most six seconds, then
  shows one notification per entry on the channel "Group activity".
  On Android they are bundled per group under a silent summary that
  opens the group and counts them, with the latest as lines; it changes
  at most once a second, as Android drops faster updates. Swiping single
  notifications away leaves the count as it was until the next one
  arrives. A group rings at most once a minute, and opening it
  from a notification clears its notifications.
- `foss` uses the distributor chosen before or the system default, else
  asks once. The account page lists the distributor apps and the Google
  services to change it; the system's picker would not show the latter.
- `foss` can also receive through the device's Google services:
  UnifiedPush's `embedded-fcm-distributor` (Apache-2.0, no code of
  Google's) registers with them, and the server sends Web Push to
  `fcm.googleapis.com` with its VAPID key, without the gateway. Google sees
  when a message comes, not what it says. As people choose `foss` to avoid
  Google, the app contacts the Google services only after the user agreed:
  it asks once per sign-in if there is no distributor app, and the account
  page offers it, takes it back and explains ntfy.

## Consequences

Notifications cover every way an entry changes without code in the use
cases, arrive up to five seconds late and survive an outage of a few minutes
of the gateway or a push service; a longer one loses them. Self-hosters reach UnifiedPush devices without a
gateway; FCM and APNs need the official gateway's key or their own app
build. The native code is tested on a device, not automatically.
