# 5. Expenses, payments and balances

- Status: accepted
- Date: 2026-11-29

## Context

Expenses are the core of Schplitt: members record what they paid, see who
owes whom and record the transfers that settle it. Groups should record for
each other without asking, members leave, and the app must work offline.

## Decision

### Expenses

- Every member records expenses, also for others. Without *edit all
  entries* (ADR 0004), members change only those they recorded or paid.
- `PUT` replaces an expense as a whole (title, category, date, amount,
  rate, payers, split, note) with the `version` it is based on; shares are
  always recomputed. Deleting marks it deleted.
- **Payers:** one or more members with fixed amounts that add up to the
  total (422 `invalid_payers`); stored in `expense_payers`. Each payer is
  credited what they paid, each participant charged their share.
- **Split:** `splitMethod` (`equal`, `shares`, `percent`, `exact`) plus
  `shares` with an optional whole `value`: weight, basis points or minor
  units. Payers and shares are converted like ADR 0003 describes.
- `exchangeRate` travels as a decimal string (`"0.9234"`), never a JSON
  number.
- **Limits:** amounts up to 10¹² minor units (sums stay exact below 2⁵³ in
  JavaScript), titles 1–200 characters, notes up to 2000.
- Saving takes a share lock on the group and checks the base currency
  (409 `base_currency_changed`).

### Categories

- Twelve built-in categories with fixed IDs and keys like `groceries`,
  translated by the clients; unknown keys show as `other`. They cannot be
  renamed (422 `built_in_category`).
- A group may delete those it does not need and restore them later; other
  groups keep them. Owners may, and everyone with *edit all entries*.
  `built_in_category_deletions` keeps what a group deleted. A built-in
  category is there or not, so deleting and restoring need no version and
  succeed when repeated. The activity log shows restoring as `created`,
  which older apps know.
- Groups add their own (1–50 characters, unique ignoring case, 409
  `name_taken`), each with an icon if they like: a key from
  `api/category-icons.json` that web and app map to their icon sets. The
  server checks only the key's form, clients show keys they do not know
  as the tag. Renaming without an icon keeps it, so older clients do not
  lose it. The activity log leaves icons out. Every member may add; the creator and owners, or everyone
  with *edit all entries*, rename and delete.
- Deleting a category, built-in or not, removes it from its expenses in
  the same transaction, which gives them a new version. Nobody is notified
  about these expenses. Restoring a built-in one does not put it back on
  them.

### Payments and balances

- A payment records money one member gave another outside the app (table
  `settlements`), in any currency, with the same permissions as expenses
  (recorded, sent or received).
- The database adds up balances from the base amounts in one statement;
  they must sum to zero. Transfers are suggested greedily, preferring
  members who were together in an entry (ADR 0003). Nothing is stored.
- Members who leave keep their balance and stay visible as `removed: true`
  while an entry names them; payments may name them. New expenses name only
  current members.
- Lists come in pages, newest first by date and ID, 50 by default and 200
  at most, with a keyset cursor.

### In the app

- Saving writes the entry into the outbox and the local store at once,
  computed with the server's rules (ported with its test cases). New
  entries have version 0; changes build on the stored version.
- Without a connection, a foreign entry is estimated with the latest
  stored ECB rate (source `estimate`, shown with ≈); the server then sets
  the day's rate.
- Balances are computed on the device with the server's method, including
  unsent entries. Adding placeholders works offline; other member and
  group changes need a connection. Leaving pushes pending changes first.
- Forms open others' entries read-only where the user may not change them.

## Consequences

One purchase stays one entry, even with several payers. Settling up means
recording the suggested transfers. An open balance of a member who left
stays until someone records a payment. Offline balances may differ from the
server's until the outbox is empty. Deleting a category leaves its expenses
without one for good.
