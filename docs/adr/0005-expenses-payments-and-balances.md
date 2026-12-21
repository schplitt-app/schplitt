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

- Every category belongs to its group. A new group starts with the
  categories the host predefines (`CATEGORIES_FILE`, by default the twelve
  usual ones), copied in its creator's language, else in English. They
  are ordinary categories: renamed, deleted and given an icon like any
  other. The group gets them as part of its creation, so they are no news
  in the activity log and have no creator.
- Names have 1–50 characters, unique in the group ignoring case (409
  `name_taken`). An icon is a key from `api/category-icons.json` that web
  and app map to their icon sets; the server checks only the key's form,
  clients show keys they do not know as the tag. Renaming without an icon
  keeps it, so older clients do not lose it. The activity log leaves icons
  out.
- Every member may add; the creator and owners, or everyone with *edit
  all entries*, rename and delete. Those a group started with have no
  creator.
- Deleting a category removes it from its expenses in the same
  transaction, which gives them a new version. Nobody is notified about
  these expenses.
- Servers before 0.1.0-rc.15 had twelve built-in categories with fixed
  IDs shared by all groups. The migration `categories_per_group` gave each
  group its copies and moved its expenses there. Older clients still send
  the fixed IDs; the database takes such an expense to the group's copy of
  that key (`template`), or saves it without a category.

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

One purchase stays one entry, even with several payers. A group's
categories are named in one language, its creator's. Settling up means
recording the suggested transfers. An open balance of a member who left
stays until someone records a payment. Offline balances may differ from the
server's until the outbox is empty. Deleting a category leaves its expenses
without one for good.
