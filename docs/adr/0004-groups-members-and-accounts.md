# 4. Groups, members and accounts

- Status: accepted
- Date: 2026-11-29

## Context

Most groups are friends who trust each other; some want stricter rules.
People join through links shared in chats, and groups often start with
placeholders for friends without an account. Accounts must be deletable
without breaking the balances of shared groups.

## Decision

### Roles and permissions

- Members are **owners** or **members**. The creator is the first owner;
  placeholders are always members.
- Owners may do everything; only they change name, base currency,
  permissions and roles, and delete the group.
- Three switches per group, all on by default, say what members may do:
  *invite*, *manage members* (placeholders, removing non-owners) and *edit
  all entries* (otherwise only those they created or paid).
- A group always keeps an owner; the use cases and a database trigger
  enforce it. Everyone may leave.
- Non-members get 404, refused members 403. Checks live in the policy
  `GroupAccess`, asked by the use cases.

### Invites

- An invite is 256 random bits, shown once; the database stores its
  SHA-256 hash. The link is `<server>/invite#<token>`: the fragment never
  reaches a server, and the API takes the token only in request bodies.
- Valid 1 hour to 30 days (default a week), unlimited or 1–1000 uses.
  Members revoke their own invites, owners all.
- An invite acts for its creator: if they leave or lose the right to
  invite, their invites are revoked for good.
- A **personal invite** hands over one placeholder, once. General links
  never take over a placeholder.
- Someone who left gets their old member back. The preview shows only the
  group's name, member count, inviter and placeholder; every invalid invite
  gets the same 404 `invalid_invite`.
- Preview and accept are rate-limited per client address (IPv6 per /64):
  20 at once, then one every 3 seconds. Behind a proxy,
  `CLIENT_ADDRESS=x-forwarded-for`.
- Limits: 100 members with an account per group (`MAX_GROUP_MEMBERS`,
  `group_full`), 50 open invites (`too_many_invites`), optionally
  `MAX_GROUPS_PER_USER` (`too_many_groups`). Expired invites are deleted
  hourly.

### Invites in the app

- The app creates, shares (share sheet, copy, QR code) and revokes invites
  online.
- Links open the app through App Links for one domain set at build time
  (`schplitt.appLinkHost`, served `assetlinks.json` from
  `ANDROID_APP_CERT_FINGERPRINTS`), through "Open in the app" on the web
  invite page (`schplitt://invite?server=<address>#<token>`), or by pasting.
- The token stays in memory only. Signed out, the app offers to connect to
  the invite's server; signed in elsewhere, it asks to sign out first.

### Profile and device settings

- Name and default currency belong to the user (`PATCH /api/v1/me`); the
  provider's name is taken only once.
- Language and primary colour belong to the device (local storage,
  preferences). Unsupported languages fall back to English. The palette is
  shared by web and app and tested for contrast.

### Deleting an account

- Every membership becomes a placeholder with the user's name. Groups with
  no other account are deleted. The only owner of a group with other
  accounts must hand over first (409 `sole_owner`); `GET /me/deletion`
  lists what will happen.
- The user row goes with sessions and devices; `created_by` and
  `updated_by` become `NULL` without notifying anyone. The activity log
  records `account_deleted`.
- With Keycloak, the server also deletes the account there through the
  client `schplitt-accounts` (`KEYCLOAK_ACCOUNTS_CLIENT_SECRET`), in the
  same transaction: if Keycloak fails, nothing is deleted (503). Other
  providers: users delete that account themselves.
- Clients ask the user to type a word before `DELETE /me`.

### Approving new accounts

- Off by default. With `ACCOUNT_APPROVAL=on`, a user created at the first
  request waits (`users.approved_at` is `NULL`). Users from before count
  as approved. The admins are the verified addresses in `ADMIN_EMAILS`;
  they need no approval. Admin is a server setting, not a provider role,
  so that it works with any OIDC provider.
- A waiting user gets 403 `account_pending` everywhere except `GET /me`
  (`approved: false`), the deletion endpoints and signing out. Web and app
  show a waiting page instead of the groups.
- The admins get a mail per new account, with a link to the web app's
  `/admin/accounts`. There they approve (`POST
  /admin/accounts/{id}/approve`) or decline (`…/reject`). Declining
  marks the account (`users.declined_at`, which approving refuses, so two
  admins at once cannot both win) and then deletes it like `DELETE /me`,
  at Keycloak too. Its issuer and subject stay in `declined_identities`:
  a token issued before cannot create the user again (401), while
  registering anew at the provider gives a new identity that waits like
  any other. The user hears either way by mail, in their language; the
  admins' mail has both languages, since Schplitt does not know theirs.
- The server sends mail itself over SMTP (`SMTP_*`, lettre); without
  `SMTP_HOST` it only logs. Mail goes out in the background: a failure is
  logged and changes nothing, and the admins still find the account in
  the list.

## Consequences

Trusting groups never see a permission prompt. A leaked link works until
it expires or is revoked. Self-hosted servers' links take one more tap in
the app. A placeholder keeps a deleted user's name until the group renames
it. The Keycloak service account can manage all users of the realm.
With approval on, the server needs SMTP settings of its own besides the
provider's; a flood of sign-ups means a flood of mail to the admins.
